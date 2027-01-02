/* Abacus Mind Website Runtime — XSS-safe DOM updates, UA detection,
 * direct in-page Cloudflare R2 download wiring, QR rendering, i18n toggle,
 * and sticky mobile download bar.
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
    showToast._timer = setTimeout(() => el.classList.remove("show"), 2200);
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

  function setText(id, val) {
    const node = document.getElementById(id);
    if (node && val !== undefined && val !== null) node.textContent = String(val);
  }

  function resolveDownloadUrl() {
    return (
      (CFG.downloadUrl || "").trim() ||
      "https://abacus-mind-download.abacus-mind-dl.workers.dev"
    );
  }

  function wireDownloadMetadata() {
    const version = CFG.appVersion || "1.0.7";
    const sizeStr = CFG.apkSizeMb || "—";
    const dateStr = CFG.releaseDate || "";
    const dlUrl = resolveDownloadUrl();

    setText("release-version", `v${version}`);
    setText("release-size", sizeStr);
    setText("release-date", dateStr);
    setText("about-version", `v${version}`);

    document.querySelectorAll("[data-download-link]").forEach((a) => {
      a.setAttribute("href", dlUrl);
      a.setAttribute("download", CFG.apkFileName || "Abacus-Mind.apk");
    });
  }

  function setupDeviceDetection() {
    const ua = navigator.userAgent || "";
    const isIOS =
      /iPhone|iPad|iPod/i.test(ua) ||
      (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
    const isAndroid = /Android/i.test(ua);

    const iosBanner = document.getElementById("ios-banner");
    const qrCard = document.getElementById("qr-card");
    if (isIOS && iosBanner) {
      iosBanner.classList.add("visible");
    }
    if (qrCard && isAndroid) {
      qrCard.setAttribute("data-device", "android");
    }

    const qrMount = document.getElementById("qr-mount");
    if (qrMount && window.AbacusQR) {
      window.AbacusQR.render(
        qrMount,
        CFG.siteUrl || "https://abacus-mind.vercel.app"
      );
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
    // Purge legacy cached release metadata from older sessions
    try {
      localStorage.removeItem("abacus_mind_release_cache_v1");
      localStorage.removeItem("abacus_mind_release_cache_v2");
    } catch (_) {}

    applyLang(currentLang());

    const langToggle = document.getElementById("lang-toggle");
    if (langToggle) {
      langToggle.addEventListener("click", () => {
        const next = currentLang() === "ar" ? "en" : "ar";
        applyLang(next);
      });
    }

    document.querySelectorAll("[data-copy-site]").forEach((btn) => {
      btn.addEventListener("click", () =>
        copyText(CFG.siteUrl || "https://abacus-mind.vercel.app")
      );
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
    wireDownloadMetadata();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
