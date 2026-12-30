package com.example.readme

import android.app.Activity
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.io.FileInputStream
import java.nio.ByteBuffer
import java.util.ArrayDeque
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.min

class MainActivity : FlutterActivity() {

    private companion object {
        const val VOLUME_KEYS_CONTROL_CHANNEL = "com.readme.app/volume_keys_control"
        const val VOLUME_KEYS_EVENT_CHANNEL = "com.readme.app/volume_keys"
        const val SAF_VAULT_CHANNEL = "com.readme.app/saf_vault"
        const val REQUEST_CODE_PICK_DIRECTORY = 42001

        val DOC_PROJECTION = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
    }

    private data class DocEntry(
        val docId: String,
        val name: String,
        val isDir: Boolean,
        val size: Long,
        val mtimeMs: Long,
    )

    @Volatile
    private var volumeKeysActive: Boolean = false

    @Volatile
    private var volumeEventSink: EventChannel.EventSink? = null

    private var pendingPickResult: MethodChannel.Result? = null
    private val safExecutor: ExecutorService = Executors.newFixedThreadPool(2)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, VOLUME_KEYS_CONTROL_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setEnabled" -> {
                    val enabled = when (val args = call.arguments) {
                        is Boolean -> args
                        is Map<*, *> -> args["enabled"] as? Boolean
                        else -> null
                    }
                    if (enabled == null) {
                        result.error("INVALID_ARGS", "Expected boolean 'enabled' argument", null)
                    } else {
                        volumeKeysActive = enabled
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, VOLUME_KEYS_EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    volumeEventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    volumeEventSink = null
                }
            }
        )

        MethodChannel(messenger, SAF_VAULT_CHANNEL).setMethodCallHandler { call, result ->
            handleSafCall(call, result)
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        val sink = volumeEventSink
        if (volumeKeysActive && sink != null) {
            when (keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP -> {
                    sink.success("up")
                    return true
                }
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    sink.success("down")
                    return true
                }
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQUEST_CODE_PICK_DIRECTORY) {
            val pending = pendingPickResult
            pendingPickResult = null
            if (pending == null) {
                return
            }
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                pending.success(null)
                return
            }
            val treeUri = data.data!!
            try {
                val readWriteFlags =
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                val grantedFlags = data.flags and readWriteFlags
                val flagsToPersist = if (grantedFlags != 0) grantedFlags else readWriteFlags
                try {
                    contentResolver.takePersistableUriPermission(treeUri, flagsToPersist)
                } catch (_: SecurityException) {
                    contentResolver.takePersistableUriPermission(
                        treeUri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION,
                    )
                }
                val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
                val rootEntry = queryDocument(treeUri, rootDocId)
                val displayName = rootEntry?.name?.takeIf { it.isNotEmpty() }
                    ?: treeUri.lastPathSegment
                    ?: "Vault"
                pending.success(
                    mapOf(
                        "uri" to treeUri.toString(),
                        "name" to displayName,
                    )
                )
            } catch (e: Exception) {
                pending.error("PERMISSION_ERROR", e.message, null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        volumeKeysActive = false
        volumeEventSink = null
        pendingPickResult = null
        safExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun handleSafCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickDirectory" -> launchDirectoryPicker(result)
            "hasPermission" -> {
                val treeUri = call.argument<String>("treeUri")
                if (treeUri.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing 'treeUri'", null)
                    return
                }
                runOnSafExecutor(result) {
                    hasPersistedReadPermission(treeUri)
                }
            }
            "listTree" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath") ?: ""
                val recursive = call.argument<Boolean>("recursive") ?: false
                if (treeUri.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing 'treeUri'", null)
                    return
                }
                runOnSafExecutor(result) {
                    listTree(treeUri, relPath, recursive)
                }
            }
            "stat" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath") ?: ""
                if (treeUri.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing 'treeUri'", null)
                    return
                }
                runOnSafExecutor(result) {
                    stat(treeUri, relPath)
                }
            }
            "readBytes" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath")
                if (treeUri.isNullOrEmpty() || relPath == null) {
                    result.error("INVALID_ARGS", "Missing 'treeUri' or 'relPath'", null)
                    return
                }
                runOnSafExecutor(result) {
                    readBytes(treeUri, relPath)
                }
            }
            "readRange" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath")
                val offset = (call.argument<Number>("offset"))?.toLong()
                val length = (call.argument<Number>("length"))?.toInt()
                if (treeUri.isNullOrEmpty() || relPath == null || offset == null || length == null) {
                    result.error(
                        "INVALID_ARGS",
                        "Missing 'treeUri', 'relPath', 'offset', or 'length'",
                        null,
                    )
                    return
                }
                runOnSafExecutor(result) {
                    readRange(treeUri, relPath, offset, length)
                }
            }
            "writeBytes" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath")
                val bytes = call.argument<ByteArray>("bytes")
                if (treeUri.isNullOrEmpty() || relPath == null || bytes == null) {
                    result.error("INVALID_ARGS", "Missing 'treeUri', 'relPath', or 'bytes'", null)
                    return
                }
                runOnSafExecutor(result) {
                    writeBytes(treeUri, relPath, bytes)
                    null
                }
            }
            "createDir" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath")
                if (treeUri.isNullOrEmpty() || relPath == null) {
                    result.error("INVALID_ARGS", "Missing 'treeUri' or 'relPath'", null)
                    return
                }
                runOnSafExecutor(result) {
                    createDir(treeUri, relPath)
                    null
                }
            }
            "rename" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath")
                val newName = call.argument<String>("newName")
                if (treeUri.isNullOrEmpty() || relPath == null || newName.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing 'treeUri', 'relPath', or 'newName'", null)
                    return
                }
                runOnSafExecutor(result) {
                    rename(treeUri, relPath, newName)
                }
            }
            "move" -> {
                val treeUri = call.argument<String>("treeUri")
                val fromRelPath = call.argument<String>("fromRelPath")
                val toRelPath = call.argument<String>("toRelPath")
                if (treeUri.isNullOrEmpty() || fromRelPath == null || toRelPath == null) {
                    result.error(
                        "INVALID_ARGS",
                        "Missing 'treeUri', 'fromRelPath', or 'toRelPath'",
                        null,
                    )
                    return
                }
                runOnSafExecutor(result) {
                    move(treeUri, fromRelPath, toRelPath)
                }
            }
            "delete" -> {
                val treeUri = call.argument<String>("treeUri")
                val relPath = call.argument<String>("relPath")
                if (treeUri.isNullOrEmpty() || relPath == null) {
                    result.error("INVALID_ARGS", "Missing 'treeUri' or 'relPath'", null)
                    return
                }
                runOnSafExecutor(result) {
                    delete(treeUri, relPath)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun runOnSafExecutor(result: MethodChannel.Result, block: () -> Any?) {
        try {
            safExecutor.execute {
                try {
                    val value = block()
                    runOnUiThread {
                        result.success(value)
                    }
                } catch (e: Exception) {
                    runOnUiThread {
                        result.error("SAF_ERROR", e.message ?: e.javaClass.simpleName, null)
                    }
                }
            }
        } catch (e: Exception) {
            runOnUiThread {
                result.error("SAF_ERROR", e.message ?: e.javaClass.simpleName, null)
            }
        }
    }

    private fun launchDirectoryPicker(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("PICK_IN_PROGRESS", "A directory picker request is already active", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
            )
        }
        pendingPickResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_CODE_PICK_DIRECTORY)
        } catch (e: Exception) {
            pendingPickResult = null
            result.error("PICK_ERROR", e.message, null)
        }
    }

    private fun hasPersistedReadPermission(treeUriStr: String): Boolean {
        return contentResolver.persistedUriPermissions.any {
            it.uri.toString() == treeUriStr && it.isReadPermission
        }
    }

    private fun normalizeRelPath(raw: String?): List<String> {
        if (raw.isNullOrBlank()) return emptyList()
        val parts = ArrayList<String>()
        for (segment in raw.split('/')) {
            if (segment.isEmpty() || segment == ".") continue
            if (segment == "..") {
                throw IllegalArgumentException("Path traversal is not allowed: $raw")
            }
            parts.add(segment)
        }
        return parts
    }

    private fun readEntryFromCursor(cursor: Cursor): DocEntry {
        val idIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
        val nameIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
        val mimeIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
        val sizeIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
        val mtimeIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)

        val docId = if (idIdx >= 0 && !cursor.isNull(idIdx)) cursor.getString(idIdx) else ""
        val name = if (nameIdx >= 0 && !cursor.isNull(nameIdx)) cursor.getString(nameIdx) else ""
        val mime = if (mimeIdx >= 0 && !cursor.isNull(mimeIdx)) cursor.getString(mimeIdx) else ""
        val size = if (sizeIdx >= 0 && !cursor.isNull(sizeIdx)) cursor.getLong(sizeIdx) else 0L
        val mtime = if (mtimeIdx >= 0 && !cursor.isNull(mtimeIdx)) cursor.getLong(mtimeIdx) else 0L

        return DocEntry(
            docId = docId,
            name = name,
            isDir = mime == DocumentsContract.Document.MIME_TYPE_DIR,
            size = size,
            mtimeMs = mtime,
        )
    }

    private fun queryDocument(treeUri: Uri, docId: String): DocEntry? {
        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
        contentResolver.query(docUri, DOC_PROJECTION, null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                return readEntryFromCursor(cursor)
            }
        }
        return null
    }

    private fun queryChildren(treeUri: Uri, parentDocId: String): List<DocEntry> {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val entries = ArrayList<DocEntry>()
        contentResolver.query(childrenUri, DOC_PROJECTION, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val entry = readEntryFromCursor(cursor)
                if (entry.docId.isNotEmpty()) {
                    entries.add(entry)
                }
            }
        }
        return entries
    }

    private fun findChild(treeUri: Uri, parentDocId: String, name: String): DocEntry? {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        contentResolver.query(childrenUri, DOC_PROJECTION, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val entry = readEntryFromCursor(cursor)
                if (entry.name == name) {
                    return entry
                }
            }
        }
        return null
    }

    private fun resolveEntry(treeUri: Uri, relPath: String): DocEntry? {
        val segments = normalizeRelPath(relPath)
        val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
        if (segments.isEmpty()) {
            return queryDocument(treeUri, rootDocId) ?: DocEntry(
                docId = rootDocId,
                name = "",
                isDir = true,
                size = 0L,
                mtimeMs = 0L,
            )
        }
        var currentDocId = rootDocId
        var currentEntry: DocEntry? = null
        for (i in segments.indices) {
            val child = findChild(treeUri, currentDocId, segments[i]) ?: return null
            if (i < segments.lastIndex && !child.isDir) {
                return null
            }
            currentDocId = child.docId
            currentEntry = child
        }
        return currentEntry
    }

    private fun ensureDirectory(treeUri: Uri, segments: List<String>): String {
        var currentDocId = DocumentsContract.getTreeDocumentId(treeUri)
        for (segment in segments) {
            val existing = findChild(treeUri, currentDocId, segment)
            if (existing != null) {
                if (!existing.isDir) {
                    throw IOException("Path component '$segment' is a file, not a directory")
                }
                currentDocId = existing.docId
            } else {
                val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, currentDocId)
                val createdUri = DocumentsContract.createDocument(
                    contentResolver,
                    parentUri,
                    DocumentsContract.Document.MIME_TYPE_DIR,
                    segment,
                ) ?: throw IOException("Failed to create directory '$segment'")
                currentDocId = DocumentsContract.getDocumentId(createdUri)
            }
        }
        return currentDocId
    }

    private fun listTree(
        treeUriStr: String,
        relPath: String,
        recursive: Boolean,
    ): List<Map<String, Any>> {
        val treeUri = Uri.parse(treeUriStr)
        val baseSegments = normalizeRelPath(relPath)
        val startEntry = resolveEntry(treeUri, relPath) ?: return emptyList()
        if (!startEntry.isDir) {
            return emptyList()
        }

        val results = ArrayList<Map<String, Any>>()
        val basePrefix = baseSegments.joinToString("/")
        val queue = ArrayDeque<Pair<String, String>>()
        queue.add(startEntry.docId to basePrefix)

        while (queue.isNotEmpty()) {
            val (dirDocId, dirPrefix) = queue.removeFirst()
            for (child in queryChildren(treeUri, dirDocId)) {
                val childRelPath = if (dirPrefix.isEmpty()) {
                    child.name
                } else {
                    "$dirPrefix/${child.name}"
                }
                results.add(
                    mapOf(
                        "relPath" to childRelPath,
                        "name" to child.name,
                        "isDir" to child.isDir,
                        "size" to child.size,
                        "mtimeMs" to child.mtimeMs,
                    )
                )
                if (recursive && child.isDir) {
                    queue.add(child.docId to childRelPath)
                }
            }
        }
        return results
    }

    private fun stat(treeUriStr: String, relPath: String): Map<String, Any>? {
        val treeUri = Uri.parse(treeUriStr)
        val entry = resolveEntry(treeUri, relPath) ?: return null
        return mapOf(
            "exists" to true,
            "isDir" to entry.isDir,
            "size" to entry.size,
            "mtimeMs" to entry.mtimeMs,
        )
    }

    private fun readBytes(treeUriStr: String, relPath: String): ByteArray? {
        val treeUri = Uri.parse(treeUriStr)
        val entry = resolveEntry(treeUri, relPath) ?: return null
        if (entry.isDir) return null
        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, entry.docId)
        return contentResolver.openInputStream(docUri)?.use { it.readBytes() }
    }

    private fun readRange(
        treeUriStr: String,
        relPath: String,
        offset: Long,
        length: Int,
    ): ByteArray? {
        if (offset < 0L || length < 0) {
            throw IllegalArgumentException("offset and length must be non-negative")
        }
        val treeUri = Uri.parse(treeUriStr)
        val entry = resolveEntry(treeUri, relPath) ?: return null
        if (entry.isDir) return null
        if (length == 0) return ByteArray(0)

        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, entry.docId)
        try {
            val pfd = contentResolver.openFileDescriptor(docUri, "r")
            if (pfd != null) {
                pfd.use { descriptor ->
                    FileInputStream(descriptor.fileDescriptor).use { fis ->
                        val channel = fis.channel
                        channel.position(offset)
                        val out = ByteArray(length)
                        val buffer = ByteBuffer.wrap(out)
                        var totalRead = 0
                        while (buffer.hasRemaining()) {
                            val read = channel.read(buffer)
                            if (read == -1) break
                            totalRead += read
                        }
                        return if (totalRead == out.size) out else out.copyOf(totalRead)
                    }
                }
            }
        } catch (_: IOException) {
            // Fall through to sequential skip on non-seekable streams/descriptors.
        } catch (_: IllegalArgumentException) {
            // Fall through to sequential skip if channel rejects positioning.
        } catch (_: UnsupportedOperationException) {
            // Fall through to openInputStream fallback.
        }

        return readRangeBySkipping(docUri, offset, length)
    }

    private fun readRangeBySkipping(docUri: Uri, offset: Long, length: Int): ByteArray? {
        contentResolver.openInputStream(docUri)?.use { input ->
            var remainingToSkip = offset
            val scratch = ByteArray(8192)
            while (remainingToSkip > 0L) {
                val skipped = input.skip(remainingToSkip)
                if (skipped > 0L) {
                    remainingToSkip -= skipped
                } else {
                    val toRead = min(remainingToSkip, scratch.size.toLong()).toInt()
                    val read = input.read(scratch, 0, toRead)
                    if (read == -1) return ByteArray(0)
                    remainingToSkip -= read.toLong()
                }
            }
            val out = ByteArray(length)
            var totalRead = 0
            while (totalRead < length) {
                val read = input.read(out, totalRead, length - totalRead)
                if (read == -1) break
                totalRead += read
            }
            return if (totalRead == out.size) out else out.copyOf(totalRead)
        }
        return null
    }

    private fun writeBytes(treeUriStr: String, relPath: String, bytes: ByteArray) {
        val treeUri = Uri.parse(treeUriStr)
        val segments = normalizeRelPath(relPath)
        if (segments.isEmpty()) {
            throw IllegalArgumentException("relPath must refer to a file")
        }
        val parentDocId = ensureDirectory(treeUri, segments.dropLast(1))
        val fileName = segments.last()
        val existing = findChild(treeUri, parentDocId, fileName)
        val docUri = if (existing != null) {
            if (existing.isDir) {
                throw IOException("Cannot overwrite directory '$relPath'")
            }
            DocumentsContract.buildDocumentUriUsingTree(treeUri, existing.docId)
        } else {
            val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, parentDocId)
            DocumentsContract.createDocument(
                contentResolver,
                parentUri,
                guessMimeType(fileName),
                fileName,
            ) ?: throw IOException("Failed to create document '$relPath'")
        }
        val out = contentResolver.openOutputStream(docUri, "wt")
            ?: throw IOException("Failed to open output stream for '$relPath'")
        out.use { stream ->
            stream.write(bytes)
            stream.flush()
        }
    }

    private fun createDir(treeUriStr: String, relPath: String) {
        val treeUri = Uri.parse(treeUriStr)
        val segments = normalizeRelPath(relPath)
        if (segments.isEmpty()) return
        ensureDirectory(treeUri, segments)
    }

    private fun rename(treeUriStr: String, relPath: String, newName: String): Boolean {
        if (newName.contains('/') || newName.contains('\\') || newName == "." || newName == "..") {
            throw IllegalArgumentException("Invalid target name: $newName")
        }
        val treeUri = Uri.parse(treeUriStr)
        val entry = resolveEntry(treeUri, relPath) ?: return false
        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, entry.docId)
        return DocumentsContract.renameDocument(contentResolver, docUri, newName) != null
    }

    private fun move(treeUriStr: String, fromRelPath: String, toRelPath: String): Boolean {
        val treeUri = Uri.parse(treeUriStr)
        val fromSegments = normalizeRelPath(fromRelPath)
        val toSegments = normalizeRelPath(toRelPath)
        if (fromSegments.isEmpty() || toSegments.isEmpty()) {
            throw IllegalArgumentException("Source and destination paths must be non-empty")
        }
        if (fromSegments == toSegments) return true

        val sourceEntry = resolveEntry(treeUri, fromRelPath) ?: return false
        val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
        val sourceParentDocId = if (fromSegments.size == 1) {
            rootDocId
        } else {
            resolveEntry(treeUri, fromSegments.dropLast(1).joinToString("/"))?.docId ?: return false
        }
        val targetParentDocId = ensureDirectory(treeUri, toSegments.dropLast(1))
        val sourceName = fromSegments.last()
        val targetName = toSegments.last()
        val sourceUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, sourceEntry.docId)

        if (sourceParentDocId == targetParentDocId) {
            return DocumentsContract.renameDocument(contentResolver, sourceUri, targetName) != null
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val sourceParentUri =
                DocumentsContract.buildDocumentUriUsingTree(treeUri, sourceParentDocId)
            val targetParentUri =
                DocumentsContract.buildDocumentUriUsingTree(treeUri, targetParentDocId)
            try {
                val movedUri = DocumentsContract.moveDocument(
                    contentResolver,
                    sourceUri,
                    sourceParentUri,
                    targetParentUri,
                )
                if (movedUri != null) {
                    if (sourceName != targetName) {
                        return DocumentsContract.renameDocument(
                            contentResolver,
                            movedUri,
                            targetName,
                        ) != null
                    }
                    return true
                }
            } catch (_: Exception) {
                // Fall back to copy + delete when provider does not support moveDocument.
            }
        }

        return copyAndDeleteFallback(treeUri, sourceEntry, targetParentDocId, targetName)
    }

    private fun copyAndDeleteFallback(
        treeUri: Uri,
        sourceEntry: DocEntry,
        targetParentDocId: String,
        targetName: String,
    ): Boolean {
        val copied = if (sourceEntry.isDir) {
            copyDirectoryRecursive(treeUri, sourceEntry.docId, targetParentDocId, targetName)
        } else {
            copyFileDocument(treeUri, sourceEntry.docId, targetParentDocId, targetName)
        }
        if (!copied) return false
        val sourceUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, sourceEntry.docId)
        return DocumentsContract.deleteDocument(contentResolver, sourceUri)
    }

    private fun copyFileDocument(
        treeUri: Uri,
        sourceDocId: String,
        targetParentDocId: String,
        targetName: String,
    ): Boolean {
        val existing = findChild(treeUri, targetParentDocId, targetName)
        val destUri = if (existing != null) {
            if (existing.isDir) return false
            DocumentsContract.buildDocumentUriUsingTree(treeUri, existing.docId)
        } else {
            val targetParentUri =
                DocumentsContract.buildDocumentUriUsingTree(treeUri, targetParentDocId)
            DocumentsContract.createDocument(
                contentResolver,
                targetParentUri,
                guessMimeType(targetName),
                targetName,
            ) ?: return false
        }
        val sourceUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, sourceDocId)
        val input = contentResolver.openInputStream(sourceUri) ?: return false
        input.use { inStream ->
            val output = contentResolver.openOutputStream(destUri, "wt") ?: return false
            output.use { outStream ->
                inStream.copyTo(outStream)
                outStream.flush()
            }
        }
        return true
    }

    private fun copyDirectoryRecursive(
        treeUri: Uri,
        sourceDirDocId: String,
        targetParentDocId: String,
        targetName: String,
    ): Boolean {
        val existing = findChild(treeUri, targetParentDocId, targetName)
        val destDirDocId = if (existing != null) {
            if (!existing.isDir) return false
            existing.docId
        } else {
            val targetParentUri =
                DocumentsContract.buildDocumentUriUsingTree(treeUri, targetParentDocId)
            val createdUri = DocumentsContract.createDocument(
                contentResolver,
                targetParentUri,
                DocumentsContract.Document.MIME_TYPE_DIR,
                targetName,
            ) ?: return false
            DocumentsContract.getDocumentId(createdUri)
        }

        for (child in queryChildren(treeUri, sourceDirDocId)) {
            val ok = if (child.isDir) {
                copyDirectoryRecursive(treeUri, child.docId, destDirDocId, child.name)
            } else {
                copyFileDocument(treeUri, child.docId, destDirDocId, child.name)
            }
            if (!ok) return false
        }
        return true
    }

    private fun delete(treeUriStr: String, relPath: String): Boolean {
        val treeUri = Uri.parse(treeUriStr)
        val entry = resolveEntry(treeUri, relPath) ?: return false
        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, entry.docId)
        return DocumentsContract.deleteDocument(contentResolver, docUri)
    }

    private fun guessMimeType(fileName: String): String {
        return when (fileName.substringAfterLast('.', "").lowercase()) {
            "epub" -> "application/epub+zip"
            "pdf" -> "application/pdf"
            "txt" -> "text/plain"
            "md", "markdown" -> "text/markdown"
            "html", "htm" -> "text/html"
            "json" -> "application/json"
            "png" -> "image/png"
            "jpg", "jpeg" -> "image/jpeg"
            "webp" -> "image/webp"
            else -> "application/octet-stream"
        }
    }
}
