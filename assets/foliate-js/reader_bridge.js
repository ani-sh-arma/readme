// Pure-JS SHA-1 fallback for WebViews that treat http://127.0.0.1 as a
// non-secure context (where crypto.subtle is unavailable), enabling IDPF
// EPUB font deobfuscation inside foliate-js/epub.js.
function sha1Digest(input) {
  let bytes;
  if (input instanceof ArrayBuffer) {
    bytes = new Uint8Array(input);
  } else if (ArrayBuffer.isView(input)) {
    bytes = new Uint8Array(input.buffer, input.byteOffset, input.byteLength);
  } else {
    bytes = new Uint8Array(0);
  }

  const bitLen = bytes.length * 8;
  const paddedLen = Math.ceil((bytes.length + 9) / 64) * 64;
  const buf = new Uint8Array(paddedLen);
  buf.set(bytes);
  buf[bytes.length] = 0x80;

  const view = new DataView(buf.buffer);
  const highBits = Math.floor(bitLen / 0x100000000);
  const lowBits = bitLen >>> 0;
  view.setUint32(paddedLen - 8, highBits, false);
  view.setUint32(paddedLen - 4, lowBits, false);

  let h0 = 0x67452301;
  let h1 = 0xefcdab89;
  let h2 = 0x98badcfe;
  let h3 = 0x10325476;
  let h4 = 0xc3d2e1f0;
  const w = new Uint32Array(80);

  const rotl = (x, n) => (x << n) | (x >>> (32 - n));

  for (let offset = 0; offset < paddedLen; offset += 64) {
    for (let i = 0; i < 16; i++) {
      w[i] = view.getUint32(offset + i * 4, false);
    }
    for (let i = 16; i < 80; i++) {
      w[i] = rotl(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
    }

    let a = h0;
    let b = h1;
    let c = h2;
    let d = h3;
    let e = h4;

    for (let i = 0; i < 80; i++) {
      let f;
      let k;
      if (i < 20) {
        f = (b & c) | (~b & d);
        k = 0x5a827999;
      } else if (i < 40) {
        f = b ^ c ^ d;
        k = 0x6ed9eba1;
      } else if (i < 60) {
        f = (b & c) | (b & d) | (c & d);
        k = 0x8f1bbcdc;
      } else {
        f = b ^ c ^ d;
        k = 0xca62c1d6;
      }

      const temp = (rotl(a, 5) + f + e + k + w[i]) >>> 0;
      e = d;
      d = c;
      c = rotl(b, 30) >>> 0;
      b = a;
      a = temp;
    }

    h0 = (h0 + a) >>> 0;
    h1 = (h1 + b) >>> 0;
    h2 = (h2 + c) >>> 0;
    h3 = (h3 + d) >>> 0;
    h4 = (h4 + e) >>> 0;
  }

  const out = new ArrayBuffer(20);
  const outView = new DataView(out);
  outView.setUint32(0, h0, false);
  outView.setUint32(4, h1, false);
  outView.setUint32(8, h2, false);
  outView.setUint32(12, h3, false);
  outView.setUint32(16, h4, false);
  return out;
}

function installCryptoSubtleFallback() {
  if (globalThis.crypto?.subtle?.digest) return;
  const subtlePolyfill = {
    async digest(algorithm, data) {
      const name = (typeof algorithm === 'string' ? algorithm : algorithm?.name || '')
        .toUpperCase()
        .replace(/_/g, '-');
      if (name === 'SHA-1' || name === 'SHA1') {
        return sha1Digest(data);
      }
      throw new Error(`Unsupported digest algorithm in fallback: ${name}`);
    },
  };

  try {
    if (globalThis.crypto) {
      Object.defineProperty(globalThis.crypto, 'subtle', {
        value: subtlePolyfill,
        configurable: true,
      });
      return;
    }
  } catch (_) {
    // Fall through to defining crypto on globalThis.
  }

  try {
    const existing = globalThis.crypto || {};
    const wrapped = Object.create(existing);
    Object.defineProperty(wrapped, 'subtle', {
      value: subtlePolyfill,
      configurable: true,
    });
    Object.defineProperty(globalThis, 'crypto', {
      value: wrapped,
      configurable: true,
    });
  } catch (_) {
    // Ignore environments where globalThis.crypto is completely non-configurable.
  }
}

installCryptoSubtleFallback();

import './view.js';
import { Overlayer } from './overlayer.js';

const MAX_SEARCH_RESULTS = 150;

const GENERIC_FONT_FAMILIES = new Set([
  'serif',
  'sans-serif',
  'monospace',
  'cursive',
  'fantasy',
  'system-ui',
  'ui-serif',
  'ui-sans-serif',
  'ui-monospace',
  'ui-rounded',
  'math',
  'emoji',
  'fangsong',
]);

const GENERIC_FONT_ALIASES = new Map([
  ['serif', 'serif'],
  ['sans', 'sans-serif'],
  ['sans-serif', 'sans-serif'],
  ['mono', 'monospace'],
  ['monospace', 'monospace'],
]);

const HIGHLIGHT_COLORS_LIGHT = {
  yellow: '#FACC15',
  green: '#4ADE80',
  blue: '#60A5FA',
  pink: '#F472B6',
  purple: '#C084FC',
};

const HIGHLIGHT_COLORS_DARK = {
  yellow: '#CA8A04',
  green: '#16A34A',
  blue: '#2563EB',
  pink: '#DB2777',
  purple: '#9333EA',
};

const FOOTNOTE_OPS_TYPES = new Set(['biblioref', 'glossref', 'noteref']);
const FOOTNOTE_ROLES = new Set(['doc-biblioref', 'doc-glossref', 'doc-noteref']);

const INTERACTIVE_SELECTOR =
  'a, button, input, select, textarea, label, summary, [role="button"], [role="link"], [contenteditable="true"]';

const view = document.getElementById('viewer') || document.querySelector('foliate-view');

let currentTheme = null;
let currentReflowable = null;
let currentCustomFonts = null;
let lastChapterTitle = '';
let lastSelectionPosted = false;
let lastAnnotationTapMs = 0;
let activeHighlights = new Map(); // cfi -> { value: cfi, color: string }
let searchToken = 0;
let scrollRemainder = 0;
let isBookReady = false;

function postMessage(payload) {
  try {
    if (window.ReadMeChannel && typeof window.ReadMeChannel.postMessage === 'function') {
      window.ReadMeChannel.postMessage(JSON.stringify(payload));
    }
  } catch (_) {
    // Avoid recursive error reporting if the channel is unavailable.
  }
}

function reportError(err, fallback = 'Unknown reader error') {
  const message =
    err instanceof Error
      ? err.message || fallback
      : typeof err === 'string' && err.length > 0
        ? err
        : fallback;
  postMessage({ type: 'error', message });
}

window.addEventListener('error', event => {
  const msg = event?.error?.message || event?.message || 'Script error';
  postMessage({ type: 'error', message: msg });
});

window.addEventListener('unhandledrejection', event => {
  reportError(event?.reason, 'Unhandled promise rejection');
});

function inferMimeType(fileName) {
  const lower = (fileName || '').toLowerCase();
  if (lower.endsWith('.cbz')) return 'application/vnd.comicbook+zip';
  if (lower.endsWith('.fb2.zip') || lower.endsWith('.fbz')) {
    return 'application/x-zip-compressed-fb2';
  }
  if (lower.endsWith('.fb2')) return 'application/x-fictionbook+xml';
  if (lower.endsWith('.epub')) return 'application/epub+zip';
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.mobi') || lower.endsWith('.azw3') || lower.endsWith('.azw')) {
    return 'application/x-mobipocket-ebook';
  }
  return 'application/octet-stream';
}

function inferFontFormat(urlOrName) {
  const lower = (urlOrName || '').split('?')[0].toLowerCase();
  if (lower.endsWith('.woff2')) return 'woff2';
  if (lower.endsWith('.woff')) return 'woff';
  if (lower.endsWith('.otf')) return 'opentype';
  return 'truetype';
}

function escapeCssString(value) {
  return String(value).replace(/\\/g, '\\\\').replace(/"/g, '\\"');
}

function formatFontFamily(rawFamily) {
  const trimmed = (rawFamily || 'serif').trim();
  if (!trimmed) return 'serif';
  const lower = trimmed.toLowerCase();
  if (GENERIC_FONT_ALIASES.has(lower)) {
    return GENERIC_FONT_ALIASES.get(lower);
  }
  if (GENERIC_FONT_FAMILIES.has(lower)) {
    return lower;
  }
  return `"${escapeCssString(trimmed)}"`;
}

function buildFontFaceCss(customFonts) {
  if (!customFonts) return '';
  const entries = [];
  if (Array.isArray(customFonts)) {
    for (const item of customFonts) {
      if (item && item.family && item.url) {
        entries.push([item.family, item.url]);
      }
    }
  } else if (typeof customFonts === 'object') {
    for (const [family, url] of Object.entries(customFonts)) {
      if (family && url) entries.push([family, url]);
    }
  }

  return entries
    .map(([family, url]) => {
      const fmt = inferFontFormat(url);
      return `@font-face {
  font-family: "${escapeCssString(family)}";
  src: url("${escapeCssString(url)}") format("${fmt}");
  font-display: swap;
}`;
    })
    .join('\n');
}

function highlightHex(colorName, isDark) {
  const palette = isDark ? HIGHLIGHT_COLORS_DARK : HIGHLIGHT_COLORS_LIGHT;
  return palette[colorName] || palette.yellow;
}

function buildStyles(theme, reflowable, customFonts) {
  const bg = theme?.backgroundColor || '#FAF8F5';
  const fg = theme?.foregroundColor || '#1D1B18';
  const accent = theme?.accentColor || '#2B6CB0';
  const isDark = Boolean(theme?.isDark);
  const rawDimming = typeof theme?.imageDimming === 'number' ? theme.imageDimming : 0;
  const imageDimming = Math.max(0, Math.min(0.5, rawDimming));
  const brightness = Math.max(0.4, 1 - imageDimming).toFixed(2);

  const fontFamily = formatFontFamily(reflowable?.fontFamily || 'serif');
  const fontSize = Math.max(10, Math.min(42, Number(reflowable?.fontSize) || 18));
  const fontWeight = Math.max(100, Math.min(900, Number(reflowable?.fontWeight) || 400));
  const lineHeight = Math.max(1.0, Math.min(3.0, Number(reflowable?.lineHeight) || 1.6));
  const letterSpacing = Number(reflowable?.letterSpacing) || 0;
  const paragraphSpacing = Math.max(0, Number(reflowable?.paragraphSpacing) || 12);
  const textAlign = reflowable?.textAlign === 'left' ? 'left' : 'justify';
  const hyphens = reflowable?.hyphenation === false ? 'none' : 'auto';
  const override = Boolean(reflowable?.overridePublisherStyles);

  const fontFaces = buildFontFaceCss(customFonts);
  const colorScheme = isDark ? 'dark' : 'light';
  const highlightOpacity = isDark ? '0.38' : '0.32';
  const highlightBlend = isDark ? 'normal' : 'multiply';

  const typoRule = override
    ? `
html, body, p, div, section, article, span, li, td, th, blockquote {
  font-family: ${fontFamily} !important;
  font-weight: ${fontWeight} !important;
  line-height: ${lineHeight} !important;
  letter-spacing: ${letterSpacing}px !important;
  text-align: ${textAlign} !important;
  hyphens: ${hyphens} !important;
  -webkit-hyphens: ${hyphens} !important;
}
html, body {
  font-size: ${fontSize}px !important;
}
p {
  margin-bottom: ${paragraphSpacing}px !important;
}`
    : `
html, body {
  font-family: ${fontFamily};
  font-size: ${fontSize}px !important;
  font-weight: ${fontWeight};
  line-height: ${lineHeight} !important;
  letter-spacing: ${letterSpacing}px;
  text-align: ${textAlign};
  hyphens: ${hyphens};
  -webkit-hyphens: ${hyphens};
}
p {
  margin-bottom: ${paragraphSpacing}px;
}`;

  const imageCss =
    imageDimming > 0
      ? `
img {
  filter: brightness(${brightness}) !important;
}`
      : '';

  const darkSvgCss = isDark
    ? `
svg {
  color: ${fg};
}
svg text,
svg tspan {
  fill: ${fg};
}
svg [stroke="#000"],
svg [stroke="#000000"],
svg [stroke="black"],
svg [stroke="#111"],
svg [stroke="#111111"] {
  stroke: ${fg};
}
svg [fill="#000"],
svg [fill="#000000"],
svg [fill="black"],
svg [fill="#111"],
svg [fill="#111111"] {
  fill: ${fg};
}`
    : '';

  return `${fontFaces}
:root {
  color-scheme: ${colorScheme};
  --overlayer-highlight-opacity: ${highlightOpacity};
  --overlayer-highlight-blend-mode: ${highlightBlend};
}
html, body {
  background-color: ${bg} !important;
  color: ${fg} !important;
}
p, div, section, article, span, li, td, th, blockquote, pre, code, h1, h2, h3, h4, h5, h6 {
  color: ${fg} !important;
  background-color: transparent !important;
}
pre, code {
  background-color: ${isDark ? 'rgba(255, 255, 255, 0.08)' : 'rgba(0, 0, 0, 0.05)'} !important;
}
a, a:link, a:visited {
  color: ${accent} !important;
}
${typoRule}
${imageCss}
${darkSvgCss}
`;
}

function applyRendererAttributes(reflowable) {
  if (!view?.renderer || view.isFixedLayout) return;
  const renderer = view.renderer;
  const flow = reflowable?.flowMode === 'scrolled' ? 'scrolled' : 'paginated';
  const horizontalMargin = Math.max(0, Number(reflowable?.horizontalMargin ?? 22));
  const verticalMargin = Math.max(0, Number(reflowable?.verticalMargin ?? 24));
  const columns = Number(reflowable?.columns ?? 0);

  const vw = Math.max(window.innerWidth || 400, 200);
  const gapPct = Math.max(1, Math.min(20, ((horizontalMargin * 2) / vw) * 100));

  let maxInlineSize = 720;
  let maxColumnCount = 2;
  if (columns === 1) {
    maxInlineSize = 1400;
    maxColumnCount = 1;
  } else if (columns === 2) {
    maxInlineSize = Math.max(360, Math.floor(vw / 2));
    maxColumnCount = 2;
  }

  renderer.setAttribute('flow', flow);
  renderer.setAttribute('gap', `${gapPct.toFixed(2)}%`);
  renderer.setAttribute('margin', `${Math.round(verticalMargin)}px`);
  renderer.setAttribute('max-inline-size', `${maxInlineSize}px`);
  renderer.setAttribute('max-column-count', String(maxColumnCount));
}

function applyVisualsInternal({ theme, reflowable, customFonts }) {
  const prevIsDark = Boolean(currentTheme?.isDark);
  if (theme) currentTheme = theme;
  if (reflowable) currentReflowable = reflowable;
  if (customFonts !== undefined) currentCustomFonts = customFonts;

  const bg = currentTheme?.backgroundColor || '#FAF8F5';
  document.documentElement.style.backgroundColor = bg;
  document.body.style.backgroundColor = bg;

  if (!view?.renderer) return;

  applyRendererAttributes(currentReflowable);
  if (typeof view.renderer.setStyles === 'function') {
    const css = buildStyles(currentTheme, currentReflowable, currentCustomFonts);
    view.renderer.setStyles(css);
  }

  if (prevIsDark !== Boolean(currentTheme?.isDark) && activeHighlights.size > 0) {
    redrawActiveHighlights();
  }
}

async function createRemoteFile(bookUrl, fileName) {
  const safeName = fileName || 'book.epub';
  const mimeType = inferMimeType(safeName);

  let size = 0;
  let supportsRanges = false;
  try {
    const head = await fetch(bookUrl, { method: 'HEAD' });
    if (!head.ok) {
      throw new Error(`HEAD ${head.status} ${head.statusText}`);
    }
    const lenHeader = head.headers.get('content-length');
    const parsedLen = lenHeader ? parseInt(lenHeader, 10) : 0;
    const acceptRanges = (head.headers.get('accept-ranges') || '').toLowerCase();
    size = Number.isFinite(parsedLen) && parsedLen > 0 ? parsedLen : 0;
    supportsRanges = acceptRanges.includes('bytes');
  } catch (_) {
    size = 0;
    supportsRanges = false;
  }

  if (!size || !supportsRanges) {
    const res = await fetch(bookUrl);
    if (!res.ok) {
      throw new Error(`Failed to fetch book: ${res.status} ${res.statusText}`);
    }
    const blob = await res.blob();
    return new File([blob], safeName, { type: mimeType });
  }

  const fetchRange = async (start, end) => {
    const normStart =
      start < 0 ? Math.max(size + start, 0) : Math.min(Math.max(start, 0), size);
    const normEnd =
      end === undefined || end === null
        ? size
        : end < 0
          ? Math.max(size + end, 0)
          : Math.min(Math.max(end, 0), size);

    if (normStart >= normEnd) {
      return new ArrayBuffer(0);
    }

    const res = await fetch(bookUrl, {
      headers: { Range: `bytes=${normStart}-${normEnd - 1}` },
    });
    if (res.status === 206) {
      return res.arrayBuffer();
    }
    if (res.ok) {
      const full = await res.arrayBuffer();
      return full.slice(normStart, normEnd);
    }
    throw new Error(`Range request failed: ${res.status} ${res.statusText}`);
  };

  return {
    name: safeName,
    type: mimeType,
    size,
    slice(start = 0, end = size, contentType = '') {
      const s = start;
      const e = end;
      return {
        type: contentType || mimeType,
        get size() {
          const ns = s < 0 ? Math.max(size + s, 0) : Math.min(Math.max(s, 0), size);
          const ne =
            e === undefined || e === null
              ? size
              : e < 0
                ? Math.max(size + e, 0)
                : Math.min(Math.max(e, 0), size);
          return Math.max(0, ne - ns);
        },
        arrayBuffer() {
          return fetchRange(s, e);
        },
        async text() {
          const buf = await fetchRange(s, e);
          return new TextDecoder().decode(buf);
        },
      };
    },
    arrayBuffer() {
      return fetchRange(0, size);
    },
    async text() {
      const buf = await fetchRange(0, size);
      return new TextDecoder().decode(buf);
    },
  };
}

function serializeToc(items) {
  if (!Array.isArray(items)) return [];
  return items.map(item => ({
    title: item?.label || '',
    href: item?.href ?? null,
    children: serializeToc(item?.subitems),
  }));
}

function flattenExcerpt(excerpt) {
  if (typeof excerpt === 'string') return excerpt;
  if (excerpt && typeof excerpt === 'object') {
    const pre = excerpt.pre || '';
    const match = excerpt.match || '';
    const post = excerpt.post || '';
    return `${pre}${match}${post}`.replace(/\s+/g, ' ').trim();
  }
  return '';
}

function isFootnoteAnchor(anchor) {
  if (!anchor) return false;
  const opsAttr = anchor.getAttributeNS?.('http://www.idpf.org/2007/ops', 'type') || '';
  const opsTypes = opsAttr.split(/\s+/);
  if (opsTypes.some(t => FOOTNOTE_OPS_TYPES.has(t))) return true;
  const roleAttr = anchor.getAttribute?.('role') || '';
  const roles = roleAttr.split(/\s+/);
  return roles.some(r => FOOTNOTE_ROLES.has(r));
}

function attachSectionListeners(doc, index) {
  if (!doc) return;

  let downX = 0;
  let downY = 0;
  let downTime = 0;

  doc.addEventListener(
    'pointerdown',
    e => {
      downX = e.clientX;
      downY = e.clientY;
      downTime = Date.now();
    },
    { passive: true },
  );

  doc.addEventListener('click', e => {
    if (Date.now() - lastAnnotationTapMs < 180) return;

    const target = e.target;
    if (target && typeof target.closest === 'function' && target.closest(INTERACTIVE_SELECTOR)) {
      return;
    }

    const sel = doc.defaultView?.getSelection?.();
    if (sel && !sel.isCollapsed && String(sel).trim().length > 0) {
      return;
    }

    const moved = Math.hypot((e.clientX ?? 0) - downX, (e.clientY ?? 0) - downY);
    const elapsed = downTime > 0 ? Date.now() - downTime : 0;
    if (moved > 14 || elapsed > 600) return;

    const frame = doc.defaultView?.frameElement;
    const frameRect = frame ? frame.getBoundingClientRect() : null;
    const vw = Math.max(window.innerWidth || 1, 1);
    const vh = Math.max(window.innerHeight || 1, 1);

    let normalizedX;
    let normalizedY;
    if (frameRect && vw > 0 && vh > 0) {
      normalizedX = (frameRect.left + e.clientX) / vw;
      normalizedY = (frameRect.top + e.clientY) / vh;
    } else {
      const dw = Math.max(doc.defaultView?.innerWidth || vw, 1);
      const dh = Math.max(doc.defaultView?.innerHeight || vh, 1);
      normalizedX = e.clientX / dw;
      normalizedY = e.clientY / dh;
    }

    normalizedX = Math.max(0, Math.min(1, normalizedX));
    normalizedY = Math.max(0, Math.min(1, normalizedY));

    postMessage({ type: 'tap', x: normalizedX, y: normalizedY });
  });

  let selectionTimer = null;
  const emitSelection = () => {
    try {
      const sel = doc.defaultView?.getSelection?.();
      const text = sel ? String(sel).trim() : '';
      if (!sel || sel.isCollapsed || !sel.rangeCount || !text) {
        if (lastSelectionPosted) {
          lastSelectionPosted = false;
          postMessage({ type: 'selection', text: '' });
        }
        return;
      }

      const range = sel.getRangeAt(0);
      const cfi = view.getCFI(index, range);
      lastSelectionPosted = true;
      postMessage({
        type: 'selection',
        text,
        cfi,
        chapterTitle: lastChapterTitle,
      });
    } catch (_) {
      // Ignore selection CFI errors on detached nodes during page flips.
    }
  };

  const scheduleSelectionCheck = () => {
    if (selectionTimer) clearTimeout(selectionTimer);
    selectionTimer = setTimeout(emitSelection, 250);
  };

  doc.addEventListener('selectionchange', scheduleSelectionCheck);
  doc.addEventListener('pointerup', scheduleSelectionCheck, { passive: true });
}

async function applyHighlightsToSection(index) {
  for (const annotation of activeHighlights.values()) {
    try {
      const resolved = view.resolveNavigation(annotation.value);
      if (resolved && resolved.index === index) {
        await view.addAnnotation(annotation);
      }
    } catch (_) {
      // Ignore malformed CFIs.
    }
  }
}

async function redrawActiveHighlights() {
  for (const annotation of activeHighlights.values()) {
    try {
      await view.addAnnotation(annotation);
    } catch (_) {
      // Ignore malformed CFIs.
    }
  }
}

view.addEventListener('relocate', e => {
  const detail = e.detail || {};
  const rawFraction = Number(detail.fraction);
  const fraction = Number.isFinite(rawFraction)
    ? Math.max(0, Math.min(1, rawFraction))
    : 0;
  const chapterTitle = detail.tocItem?.label || '';
  const chapterIndex =
    typeof detail.section?.current === 'number' ? detail.section.current : null;
  const page =
    typeof detail.location?.current === 'number' ? detail.location.current + 1 : null;
  const totalPages =
    typeof detail.location?.total === 'number' && detail.location.total > 0
      ? detail.location.total
      : null;

  lastChapterTitle = chapterTitle;
  postMessage({
    type: 'relocate',
    cfi: detail.cfi ?? null,
    fraction,
    chapterTitle,
    chapterIndex,
    page,
    totalPages,
  });
});

view.addEventListener('load', e => {
  const { doc, index } = e.detail || {};
  attachSectionListeners(doc, index);
});

view.addEventListener('create-overlay', e => {
  const { index } = e.detail || {};
  if (typeof index === 'number' && activeHighlights.size > 0) {
    // Defer one microtask so foliate-paginator finishes attaching the overlayer.
    queueMicrotask(() => applyHighlightsToSection(index));
  }
});

view.addEventListener('draw-annotation', e => {
  const { draw, annotation } = e.detail || {};
  if (typeof draw !== 'function') return;
  const color = highlightHex(annotation?.color, Boolean(currentTheme?.isDark));
  draw(Overlayer.highlight, { color });
});

view.addEventListener('show-annotation', e => {
  lastAnnotationTapMs = Date.now();
  const cfi = e.detail?.value;
  if (cfi) {
    postMessage({ type: 'annotationTap', cfi });
  }
});

view.addEventListener('external-link', e => {
  e.preventDefault();
  const href = e.detail?.href;
  if (href) {
    postMessage({ type: 'externalLink', href });
  }
});

view.addEventListener('link', e => {
  const { a, href } = e.detail || {};
  if (a && isFootnoteAnchor(a)) {
    postMessage({
      type: 'footnote',
      href: href || '',
      text: (a.textContent || '').trim(),
    });
  }
});

window.ReadMeBridge = {
  async openBook({ bookUrl, fileName, initialCfi, theme, reflowable, customFonts }) {
    try {
      isBookReady = false;
      activeHighlights.clear();
      lastSelectionPosted = false;
      lastChapterTitle = '';
      scrollRemainder = 0;

      if (view.book) {
        view.close();
      }

      if (theme) currentTheme = theme;
      if (reflowable) currentReflowable = reflowable;
      currentCustomFonts = customFonts ?? null;

      const bg = currentTheme?.backgroundColor || '#FAF8F5';
      document.documentElement.style.backgroundColor = bg;
      document.body.style.backgroundColor = bg;

      const file = await createRemoteFile(bookUrl, fileName);
      await view.open(file);

      applyVisualsInternal({ theme: currentTheme, reflowable: currentReflowable, customFonts: currentCustomFonts });

      try {
        await view.init({
          lastLocation: initialCfi || null,
          showTextStart: !initialCfi,
        });
      } catch (_) {
        await view.init({ showTextStart: true });
      }

      applyVisualsInternal({ theme: currentTheme, reflowable: currentReflowable, customFonts: currentCustomFonts });

      const toc = serializeToc(view.book?.toc);
      const totalSections = Array.isArray(view.book?.sections)
        ? view.book.sections.length
        : 0;
      isBookReady = true;
      postMessage({ type: 'ready', toc, totalSections });
    } catch (err) {
      reportError(err, 'Failed to open book');
    }
  },

  applyVisuals(config) {
    try {
      applyVisualsInternal(config || {});
    } catch (err) {
      reportError(err, 'Failed to apply visual settings');
    }
  },

  async next() {
    if (!isBookReady) return;
    try {
      await view.next();
    } catch (err) {
      reportError(err, 'Failed to turn to next page');
    }
  },

  async prev() {
    if (!isBookReady) return;
    try {
      await view.prev();
    } catch (err) {
      reportError(err, 'Failed to turn to previous page');
    }
  },

  async goTo(target) {
    if (!isBookReady || target === null || target === undefined) return;
    try {
      await view.goTo(target);
    } catch (err) {
      reportError(err, 'Failed to navigate to target');
    }
  },

  async goToFraction(frac) {
    if (!isBookReady) return;
    try {
      const clamped = Math.max(0, Math.min(1, Number(frac) || 0));
      await view.goToFraction(clamped);
    } catch (err) {
      reportError(err, 'Failed to navigate to fraction');
    }
  },

  async search(query) {
    const token = ++searchToken;
    const trimmed = typeof query === 'string' ? query.trim() : '';
    if (!isBookReady || !trimmed) {
      if (isBookReady) view.clearSearch();
      postMessage({ type: 'searchResults', results: [] });
      return;
    }

    const results = [];
    try {
      for await (const result of view.search({ query: trimmed })) {
        if (token !== searchToken) return;
        if (result === 'done') break;
        if (!result || typeof result !== 'object') continue;

        if (Array.isArray(result.subitems)) {
          const chapterTitle = result.label || '';
          for (const item of result.subitems) {
            results.push({
              excerpt: flattenExcerpt(item.excerpt),
              cfi: item.cfi ?? null,
              chapterTitle,
            });
            if (results.length >= MAX_SEARCH_RESULTS) break;
          }
        } else if (result.cfi) {
          results.push({
            excerpt: flattenExcerpt(result.excerpt),
            cfi: result.cfi,
            chapterTitle: lastChapterTitle,
          });
        }

        if (results.length >= MAX_SEARCH_RESULTS) break;
      }

      if (token === searchToken) {
        postMessage({ type: 'searchResults', results });
      }
    } catch (err) {
      if (token === searchToken) {
        reportError(err, 'Search failed');
        postMessage({ type: 'searchResults', results });
      }
    }
  },

  clearSearch() {
    searchToken++;
    try {
      view.clearSearch();
    } catch (_) {
      // Ignore if book is not yet open.
    }
  },

  async syncHighlights(list) {
    if (!isBookReady || !Array.isArray(list)) return;

    const nextMap = new Map();
    for (const item of list) {
      if (item && typeof item.cfi === 'string' && item.cfi.length > 0) {
        nextMap.set(item.cfi, {
          value: item.cfi,
          color: item.color || 'yellow',
        });
      }
    }

    for (const [cfi, existing] of activeHighlights.entries()) {
      if (!nextMap.has(cfi)) {
        try {
          await view.deleteAnnotation(existing);
        } catch (_) {
          // Ignore removal errors on unloaded sections.
        }
      }
    }

    for (const [cfi, nextItem] of nextMap.entries()) {
      const existing = activeHighlights.get(cfi);
      if (!existing || existing.color !== nextItem.color) {
        try {
          await view.addAnnotation(nextItem);
        } catch (_) {
          // Ignore malformed CFIs or unloaded sections.
        }
      }
    }

    activeHighlights = nextMap;
  },

  async scrollBy(px) {
    if (!isBookReady || view.isFixedLayout || !view.renderer) return;
    const rawDelta = Number(px);
    if (!Number.isFinite(rawDelta) || rawDelta === 0) return;

    scrollRemainder += rawDelta;
    const step = Math.trunc(scrollRemainder);
    if (step === 0) return;
    scrollRemainder -= step;

    const renderer = view.renderer;
    try {
      if (!renderer.scrolled) return;
      const before = renderer.start ?? 0;
      // In paginator.js, horizontal writing-mode scrolled views map `dx` to scrollTop.
      renderer.scrollBy(step, 0);
      const after = renderer.start ?? 0;
      if (Math.abs(after - before) < 0.5 && step > 0) {
        const remaining = (renderer.viewSize ?? 0) - (renderer.end ?? 0);
        if (remaining <= 2) {
          await view.next();
        } else {
          await renderer.next(step);
        }
      }
    } catch (_) {
      // Fallback if #scrollBounds has not yet been initialized.
      try {
        if (step > 0) {
          await renderer.next(step);
        } else {
          await renderer.prev(Math.abs(step));
        }
      } catch (_) {
        // Ignore transient scroll errors during section swaps.
      }
    }
  },
};
