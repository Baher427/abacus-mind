// Vercel Serverless Function — Direct Cloudflare R2 APK Download Redirect
// Set the Vercel Environment Variable `R2_APK_URL` OR paste your public R2 URL
// on the line below (`FALLBACK_R2_URL`).
const FALLBACK_R2_URL = "https://pub-REPLACE-WITH-YOUR-R2-DOMAIN.r2.dev/Abacus-Mind-v1.0.7-arm.apk";

module.exports = function handler(req, res) {
  const targetUrl = (process.env.R2_APK_URL || FALLBACK_R2_URL).trim();
  const isConfigured =
    targetUrl.startsWith("https://") &&
    !targetUrl.includes("REPLACE-WITH-YOUR-R2-DOMAIN");

  res.setHeader("Cache-Control", "no-store, max-age=0");
  res.setHeader("X-Content-Type-Options", "nosniff");

  if (!isConfigured) {
    res.status(503).setHeader("Content-Type", "application/json; charset=utf-8");
    res.end(
      JSON.stringify({
        status: "preparing",
        message_ar: "جارٍ تجهيز رابط التحميل المباشر، يرجى المحاولة بعد قليل.",
        message_en: "Direct download link is being prepared. Please try again shortly."
      })
    );
    return;
  }

  res.writeHead(302, {
    Location: targetUrl,
    "Content-Disposition": 'attachment; filename="Abacus-Mind-v1.0.7-arm.apk"'
  });
  res.end();
};
