const UPSTREAM_APK_URL =
  "https://github.com/Baher427/abacus-mind/releases/download/v1.0.7/Abacus-Mind-v1.0.7-arm.apk";

export default {
  async fetch(request) {
    const method = request.method.toUpperCase();

    if (method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: {
          "Access-Control-Allow-Origin": "https://abacus-mind.vercel.app",
          "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
          "Access-Control-Max-Age": "86400",
        },
      });
    }

    if (method !== "GET" && method !== "HEAD") {
      return new Response("Method Not Allowed", {
        status: 405,
        headers: { Allow: "GET, HEAD, OPTIONS" },
      });
    }

    const upstreamHeaders = new Headers({
      "User-Agent": "AbacusMind-Download/1.0",
    });
    const range = request.headers.get("Range");
    if (range) {
      upstreamHeaders.set("Range", range);
    }

    let upstream;
    try {
      upstream = await fetch(UPSTREAM_APK_URL, {
        method,
        headers: upstreamHeaders,
        redirect: "follow",
      });
    } catch {
      return new Response("Download temporarily unavailable.", {
        status: 502,
        headers: { "Content-Type": "text/plain; charset=utf-8" },
      });
    }

    if (!upstream.ok && upstream.status !== 206) {
      return new Response("Download asset unavailable.", {
        status: 502,
        headers: { "Content-Type": "text/plain; charset=utf-8" },
      });
    }

    const responseHeaders = new Headers({
      "Content-Type": "application/vnd.android.package-archive",
      "Content-Disposition": 'attachment; filename="Abacus-Mind.apk"',
      "Cache-Control": "public, max-age=3600",
      "X-Content-Type-Options": "nosniff",
      "Accept-Ranges": "bytes",
    });

    const contentLength = upstream.headers.get("Content-Length");
    if (contentLength) {
      responseHeaders.set("Content-Length", contentLength);
    }
    const contentRange = upstream.headers.get("Content-Range");
    if (contentRange) {
      responseHeaders.set("Content-Range", contentRange);
    }
    const etag = upstream.headers.get("ETag");
    if (etag) {
      responseHeaders.set("ETag", etag);
    }

    return new Response(method === "HEAD" ? null : upstream.body, {
      status: upstream.status === 206 ? 206 : 200,
      headers: responseHeaders,
    });
  },
};
