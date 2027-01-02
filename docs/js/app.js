/* Abacus Mind Website Runtime — XSS-safe DOM updates, UA detection,
 * GitHub Releases latest metadata (15-min cache), QR rendering, i18n toggle,
 * SHA-256 copy, and sticky mobile download bar.
 */
(function () {
  "use strict";

  const CFG = window.ABACUS_CONFIG || {};
  const I18N = window.ABACUS_I18N || {};
  const LANG_KEY = "abacus_mind_lang_v1";

  function showToast(msg) {
    let el = document.getElementById("abacus-toast");
    if (!el) {
      el = document.createElement("div");
      el.id = "abacus-toast";
      el.className = "toast";
      el.setAttribute("role", "status");
      el.setAttribute("aria-live", "polite");
      document.body.appendChild(el);
    }
    el.textContent = msg;
    el.classList.add("show");
    clearTimeout(showToast._timer);
    showToast._timer = setTimeout(() => el.classList.remove("show"), 2000);
  }

  function currentLang() {
    const saved = localStorage.getItem(LANG_KEY);
    return saved === "en" ? "en" : "ar";
  }

  function applyLang(lang) {
    const dict = I18N[lang] || I18N.ar || {};
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === "ar" ? "rtl" : "ltr";

    document.querySelectorAll("[data-i18n]").forEach((node) => {
      const key = node.getAttribute("data-i18n");
      if (dict[key]) node.textContent = dict[key];
    });

    document.querySelectorAll("[data-lang-show]").forEach((node) => {
      node.style.display =
        node.getAttribute("data-lang-show") === lang ? "" : "none";
    });

    const toggle = document.getElementById("lang-toggle");
    if (toggle && dict.langToggle) {
      toggle.textContent = dict.langToggle;
    }

    localStorage.setItem(LANG_KEY, lang);
  }

  function copyText(text) {
    const dict = I18N[currentLang()] || I18N.ar || {};
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard
        .writeText(text)
        .then(() => showToast(dict.copiedToast || "Copied"))
        .catch(() => fallbackCopy(text, dict));
    } else {
      fallbackCopy(text, dict);
    }
  }

  function fallbackCopy(text, dict) {
    const ta = document.createElement("textarea");
    ta.value = text;
    ta.setAttribute("readonly", "");
    ta.style.position = "fixed";
    ta.style.left = "-9999px";
    document.body.appendChild(ta);
    ta.select();
    try {
      document.execCommand("copy");
      showToast(dict.copiedToast || "Copied");
    } catch (_) {}
    document.body.removeChild(ta);
  }

  function formatBytesMb(bytes) {
    if (!bytes || bytes <= 0) return CFG.fallbackSizeMb || "—";
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  function setText(id, val) {
    const node = document.getElementById(id);
    if (node && val !== undefined && val !== null) node.textContent = String(val);
  }

  function setDownloadLinks(url) {
    if (!url || !url.startsWith("https://")) return;
    document.querySelectorAll("[data-download-link]").forEach((a) => {
      a.setAttribute("href", url);
    });
  }

  function applyReleaseData(data) {
    const version = data.version || CFG.fallbackVersion || "1.0.6";
    const sizeStr = data.sizeBytes ? formatBytesMb(data.sizeBytes) : (CFG.fallbackSizeMb || "—");
    const dateStr = data.date ? String(data.date).slice(0, 10) : (CFG.fallbackDate || "");
    const dlUrl = data.downloadUrl || CFG.fallbackDownloadUrl;
    const relUrl = data.releaseUrl || CFG.fallbackReleaseUrl;
    const sha = data.sha256 || CFG.fallbackSha256 || "";

    setText("release-version", `v${version}`);
    setText("release-size", sizeStr);
    setText("release-date", dateStr);
    setText("about-version", `v${version}`);
    setText("sha256-value", sha);
    setDownloadLinks(dlUrl);

    const relAnchor = document.getElementById("release-page-link");
    if (relAnchor && relUrl && relUrl.startsWith("https://")) {
      relAnchor.setAttribute("href", relUrl);
    }

    const notesEl = document.getElementById("release-notes-body");
    if (notesEl) {
      notesEl.textContent =
        data.notes && data.notes.trim().length > 0
          ? data.notes.trim()
          : "Abacus Mind — Signed ARM release verified via SHA-256.";
    }
  }

  function extractShaFromNotes(text) {
    if (!text) return null;
    const m = String(text).match(/\b[a-fA-F0-9]{64}\b/);
    return m ? m[0].toLowerCase() : null;
  }

  async function loadLatestRelease() {
    // Paint verified fallback metadata immediately (zero layout shift / zero wait)
    applyReleaseData({
      version: CFG.fallbackVersion,
      sizeBytes: CFG.fallbackSizeBytes,
      date: CFG.fallbackDate,
      downloadUrl: CFG.fallbackDownloadUrl,
      releaseUrl: CFG.fallbackReleaseUrl,
      sha256: CFG.fallbackSha256,
      notes: "",
    });

    if (!CFG.owner || !CFG.repo) return;

    // Check 15-minute localStorage cache
    try {
      const raw = localStorage.getItem(CFG.cacheKey);
      if (raw) {
        const cached = JSON.parse(raw);
        if (cached && cached.ts && Date.now() - cached.ts < (CFG.cacheTtlMs || 900000)) {
          applyReleaseData(cached.data);
          return;
        }
      }
    } catch (_) {}

    try {
      const apiUrl = `https://api.github.com/repos/${encodeURIComponent(CFG.owner)}/${encodeURIComponent(CFG.repo)}/releases/latest`;
      const res = await fetch(apiUrl, { headers: { Accept: "application/vnd.github+json" } });
      if (!res.ok) return;
      const json = await res.json();
      const assets = Array.isArray(json.assets) ? json.assets : [];
      const apkAsset =
        assets.find((a) => typeof a.name === "string" && a.name.toLowerCase().endsWith(".apk")) ||
        null;

      const parsed = {
        version: typeof json.tag_name === "string" ? json.tag_name.replace(/^v/i, "") : CFG.fallbackVersion,
        sizeBytes: apkAsset && typeof apkAsset.size === "number" ? apkAsset.size : CFG.fallbackSizeBytes,
        date: json.published_at || CFG.fallbackDate,
        downloadUrl: apkAsset && typeof apkAsset.browser_download_url === "string"
          ? apkAsset.browser_download_url
          : CFG.fallbackDownloadUrl,
        releaseUrl: typeof json.html_url === "string" ? json.html_url : CFG.fallbackReleaseUrl,
        sha256: extractShaFromNotes(json.body) || CFG.fallbackSha256,
        notes: typeof json.body === "string" ? json.body : "",
      };

      applyReleaseData(parsed);
      try {
        localStorage.setItem(CFG.cacheKey, JSON.stringify({ ts: Date.now(), data: parsed }));
      } catch (_) {}
    } catch (_) {
      // Offline or rate-limited: fallback data already visible.
    }
  }

  function setupDeviceDetection() {
    const ua = navigator.userAgent || "";
    const isIOS = /iPhone|iPad|iPod/i.test(ua) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
    const isAndroid = /Android/i.test(ua);

    const iosBanner = document.getElementById("ios-banner");
    const qrCard = document.getElementById("qr-card");
    if (isIOS && iosBanner) {
      iosBanner.classList.add("visible");
    }
    if (qrCard && isAndroid) {
      // Keep QR helpful on desktop; compact/secondary on Android
      qrCard.setAttribute("data-device", "android");
    }

    const qrMount = document.getElementById("qr-mount");
    if (qrMount && window.AbacusQR) {
      window.AbacusQR.render(qrMount, CFG.siteUrl || "https://abacus-mind.vercel.app");
    }
  }

  function setupStickyMobileBar() {
    const bar = document.getElementById("mobile-sticky-bar");
    const heroCta = document.getElementById("hero-cta-anchor");
    if (!bar || !heroCta || !("IntersectionObserver" in window)) return;

    document.body.classList.add("has-sticky-bar");
    const observer = new IntersectionObserver(
      (entries) => {
        const entry = entries[0];
        if (!entry) return;
        bar.classList.toggle("visible", !entry.isIntersecting);
      },
      { threshold: 0.1 }
    );
    observer.observe(heroCta);
  }

  function init() {
    applyLang(currentLang());

    const langToggle = document.getElementById("lang-toggle");
    if (langToggle) {
      langToggle.addEventListener("click", () => {
        const next = currentLang() === "ar" ? "en" : "ar";
        applyLang(next);
      });
    }

    const copyShaBtn = document.getElementById("copy-sha-btn");
    if (copyShaBtn) {
      copyShaBtn.addEventListener("click", () => {
        const val = document.getElementById("sha256-value")?.textContent || CFG.fallbackSha256 || "";
        if (val) copyText(val);
      });
    }

    document.querySelectorAll("[data-copy-site]").forEach((btn) => {
      btn.addEventListener("click", () => copyText(CFG.siteUrl || "https://abacus-mind.vercel.app"));
    });

    document.querySelectorAll("[data-share-site]").forEach((btn) => {
      btn.addEventListener("click", async () => {
        const url = CFG.siteUrl || "https://abacus-mind.vercel.app";
        if (navigator.share) {
          try {
            await navigator.share({ title: "Abacus Mind", url });
            return;
          } catch (_) {}
        }
        copyText(url);
      });
    });

    setupDeviceDetection();
    setupStickyMobileBar();
    loadLatestRelease();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
