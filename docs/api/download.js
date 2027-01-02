// Vercel Serverless Function fallback redirect to the Cloudflare Worker
const WORKER_DOWNLOAD_URL =
  process.env.DOWNLOAD_URL ||
  "https://abacus-mind-download.abacus-mind-dl.workers.dev";

module.exports = function handler(req, res) {
  res.setHeader("Cache-Control", "no-store, max-age=0");
  res.setHeader("X-Content-Type-Options", "nosniff");
  res.writeHead(302, { Location: WORKER_DOWNLOAD_URL });
  res.end();
};
