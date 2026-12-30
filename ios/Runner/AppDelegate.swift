import Flutter
import MobileCoreServices
import UIKit
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private static let vaultChannelName = "com.readme.app/ios_vault"

  private var vaultChannel: FlutterMethodChannel?
  private var pendingPickResult: FlutterResult?
  private var activeURLs: [String: URL] = [:]

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: Self.vaultChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleVaultCall(call, result: result)
    }
    vaultChannel = channel
  }

  deinit {
    for url in activeURLs.values {
      url.stopAccessingSecurityScopedResource()
    }
    activeURLs.removeAll()
  }

  private func handleVaultCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "pickDirectory":
      pickDirectory(result: result)
    case "resolveBookmark":
      resolveBookmark(arguments: call.arguments, result: result)
    case "stopAccessing":
      stopAccessing(arguments: call.arguments, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func pickDirectory(result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      if self.pendingPickResult != nil {
        result(
          FlutterError(
            code: "PICK_IN_PROGRESS",
            message: "A directory picker request is already active.",
            details: nil
          )
        )
        return
      }
      guard let presenter = self.topViewController() else {
        result(
          FlutterError(
            code: "NO_VIEW_CONTROLLER",
            message: "Unable to find a view controller to present the document picker.",
            details: nil
          )
        )
        return
      }

      let picker: UIDocumentPickerViewController
      if #available(iOS 14.0, *) {
        picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
      } else {
        picker = UIDocumentPickerViewController(
          documentTypes: [kUTTypeFolder as String],
          in: .open
        )
      }
      picker.delegate = self
      picker.allowsMultipleSelection = false
      self.pendingPickResult = result
      presenter.present(picker, animated: true)
    }
  }

  private func resolveBookmark(arguments: Any?, result: @escaping FlutterResult) {
    let bookmarkBase64: String?
    if let dict = arguments as? [String: Any] {
      bookmarkBase64 = dict["bookmark"] as? String
    } else {
      bookmarkBase64 = arguments as? String
    }
    guard let bookmarkString = bookmarkBase64,
          let bookmarkData = Data(base64Encoded: bookmarkString) else {
      result(
        FlutterError(
          code: "INVALID_ARGS",
          message: "Missing or invalid base64 'bookmark' argument.",
          details: nil
        )
      )
      return
    }

    do {
      var isStale = false
      let url = try URL(
        resolvingBookmarkData: bookmarkData,
        options: [],
        relativeTo: nil,
        bookmarkDataIsStale: &isStale
      )

      let startedAccess: Bool
      if activeURLs[url.path] == nil {
        startedAccess = url.startAccessingSecurityScopedResource()
        if startedAccess {
          activeURLs[url.path] = url
        }
      } else {
        startedAccess = false
      }

      let refreshedBookmark: String
      if isStale {
        do {
          let refreshedData = try url.bookmarkData(
            options: .minimalBookmark,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
          )
          refreshedBookmark = refreshedData.base64EncodedString()
        } catch {
          if startedAccess {
            url.stopAccessingSecurityScopedResource()
            activeURLs.removeValue(forKey: url.path)
          }
          throw error
        }
      } else {
        refreshedBookmark = bookmarkString
      }

      result([
        "path": url.path,
        "isStale": isStale,
        "bookmark": refreshedBookmark,
      ])
    } catch {
      result(
        FlutterError(
          code: "BOOKMARK_ERROR",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }

  private func stopAccessing(arguments: Any?, result: @escaping FlutterResult) {
    let pathValue: String?
    if let dict = arguments as? [String: Any] {
      pathValue = dict["path"] as? String
    } else {
      pathValue = arguments as? String
    }
    guard let path = pathValue else {
      result(
        FlutterError(
          code: "INVALID_ARGS",
          message: "Missing 'path' argument.",
          details: nil
        )
      )
      return
    }

    if let url = activeURLs.removeValue(forKey: path) {
      url.stopAccessingSecurityScopedResource()
    }
    result(nil)
  }

  private func topViewController() -> UIViewController? {
    let keyWindow: UIWindow?
    if #available(iOS 15.0, *) {
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      keyWindow = scenes
        .filter { $0.activationState == .foregroundActive }
        .flatMap { $0.windows }
        .first { $0.isKeyWindow }
        ?? scenes
          .flatMap { $0.windows }
          .first { $0.isKeyWindow }
    } else {
      keyWindow = UIApplication.shared.windows.first { $0.isKeyWindow }
    }
    var controller = keyWindow?.rootViewController ?? window?.rootViewController
    while let presented = controller?.presentedViewController {
      controller = presented
    }
    return controller
  }

  // MARK: - UIDocumentPickerDelegate

  func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
  ) {
    guard let pending = pendingPickResult else { return }
    pendingPickResult = nil

    guard let url = urls.first else {
      pending(nil)
      return
    }

    let startedAccess: Bool
    if activeURLs[url.path] == nil {
      startedAccess = url.startAccessingSecurityScopedResource()
    } else {
      startedAccess = false
    }

    do {
      let bookmarkData = try url.bookmarkData(
        options: .minimalBookmark,
        includingResourceValuesForKeys: nil,
        relativeTo: nil
      )
      if startedAccess {
        activeURLs[url.path] = url
      }
      pending([
        "path": url.path,
        "bookmark": bookmarkData.base64EncodedString(),
        "name": url.lastPathComponent,
      ])
    } catch {
      if startedAccess {
        url.stopAccessingSecurityScopedResource()
      }
      pending(
        FlutterError(
          code: "BOOKMARK_ERROR",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    guard let pending = pendingPickResult else { return }
    pendingPickResult = nil
    pending(nil)
  }
}
