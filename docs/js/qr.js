/* Compact Self-Contained QR Code SVG Generator (Byte mode, Version 2-L/M, zero external APIs)
 * Adapted standard ISO/IEC 18004 matrix + Reed-Solomon GF(256) encoder for short HTTPS URLs.
 */
(function () {
  "use strict";

  // GF(256) tables with primitive polynomial 0x11D
  const EXP = new Uint8Array(512);
  const LOG = new Uint8Array(256);
  let x = 1;
  for (let i = 0; i < 255; i++) {
    EXP[i] = x;
    LOG[x] = i;
    x <<= 1;
    if (x & 0x100) x ^= 0x11d;
  }
  for (let i = 255; i < 512; i++) EXP[i] = EXP[i - 255];

  function gfMul(a, b) {
    return a === 0 || b === 0 ? 0 : EXP[LOG[a] + LOG[b]];
  }

  function rsGenerator(ecLen) {
    let g = [1];
    for (let i = 0; i < ecLen; i++) {
      const next = new Array(g.length + 1).fill(0);
      const factor = EXP[i];
      for (let j = 0; j < g.length; j++) {
        next[j] ^= g[j];
        next[j + 1] ^= gfMul(g[j], factor);
      }
      g = next;
    }
    return g;
  }

  function rsEncode(data, ecLen) {
    const gen = rsGenerator(ecLen);
    const res = new Uint8Array(ecLen);
    for (const byte of data) {
      const factor = byte ^ res[0];
      res.copyWithin(0, 1);
      res[ecLen - 1] = 0;
      for (let j = 0; j < ecLen; j++) {
        res[j] ^= gfMul(gen[j + 1], factor);
      }
    }
    return res;
  }

  // Version configs (ECC level L, single block for <= 53 bytes)
  const VERSIONS = [
    null,
    { ver: 1, size: 21, dataBytes: 19, ecBytes: 7, align: [] },
    { ver: 2, size: 25, dataBytes: 34, ecBytes: 10, align: [6, 18] },
    { ver: 3, size: 29, dataBytes: 55, ecBytes: 15, align: [6, 22] },
    { ver: 4, size: 33, dataBytes: 80, ecBytes: 20, align: [6, 26] },
  ];

  function encodeQr(text) {
    const bytes = new TextEncoder().encode(text);
    const cfg = VERSIONS.find((v) => v && bytes.length + 2 <= v.dataBytes);
    if (!cfg) return null;

    // Bit buffer
    const bits = [];
    const pushBits = (val, len) => {
      for (let i = len - 1; i >= 0; i--) bits.push((val >> i) & 1);
    };

    pushBits(0b0100, 4); // Byte mode
    pushBits(bytes.length, 8); // Count for V1-V9
    for (const b of bytes) pushBits(b, 8);

    const totalDataBits = cfg.dataBytes * 8;
    const term = Math.min(4, totalDataBits - bits.length);
    for (let i = 0; i < term; i++) bits.push(0);
    while (bits.length % 8 !== 0) bits.push(0);

    const data = new Uint8Array(cfg.dataBytes);
    for (let i = 0; i < bits.length / 8; i++) {
      let b = 0;
      for (let j = 0; j < 8; j++) b = (b << 1) | bits[i * 8 + j];
      data[i] = b;
    }
    const pads = [0xec, 0x11];
    let p = 0;
    for (let i = bits.length / 8; i < cfg.dataBytes; i++) {
      data[i] = pads[p++ & 1];
    }

    const ec = rsEncode(data, cfg.ecBytes);
    const codewords = new Uint8Array(data.length + ec.length);
    codewords.set(data);
    codewords.set(ec, data.length);

    const n = cfg.size;
    const mod = Array.from({ length: n }, () => new Array(n).fill(null));
    const isFunc = Array.from({ length: n }, () => new Array(n).fill(false));

    function setFunc(r, c, val) {
      if (r < 0 || c < 0 || r >= n || c >= n) return;
      mod[r][c] = !!val;
      isFunc[r][c] = true;
    }

    function drawFinder(top, left) {
      for (let dr = -1; dr <= 7; dr++) {
        for (let dc = -1; dc <= 7; dc++) {
          const r = top + dr;
          const c = left + dc;
          if (r < 0 || c < 0 || r >= n || c >= n) continue;
          const inside = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
          const outer = dr === 0 || dr === 6 || dc === 0 || dc === 6;
          const inner = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
          setFunc(r, c, inside && (outer || inner));
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, n - 7);
    drawFinder(n - 7, 0);

    // Alignment pattern for V2+
    if (cfg.align.length >= 2) {
      const ac = cfg.align[1];
      for (let dr = -2; dr <= 2; dr++) {
        for (let dc = -2; dc <= 2; dc++) {
          const dist = Math.max(Math.abs(dr), Math.abs(dc));
          setFunc(ac + dr, ac + dc, dist !== 1);
        }
      }
    }

    // Timing patterns
    for (let i = 8; i < n - 8; i++) {
      if (!isFunc[6][i]) setFunc(6, i, i % 2 === 0);
      if (!isFunc[i][6]) setFunc(i, 6, i % 2 === 0);
    }

    // Dark module
    setFunc(n - 8, 8, true);

    // Reserve format info cells
    for (let i = 0; i < 9; i++) {
      if (!isFunc[8][i]) setFunc(8, i, false);
      if (!isFunc[i][8]) setFunc(i, 8, false);
    }
    for (let i = 0; i < 8; i++) {
      if (!isFunc[8][n - 1 - i]) setFunc(8, n - 1 - i, false);
      if (!isFunc[n - 1 - i][8]) setFunc(n - 1 - i, 8, false);
    }

    // Place data bits in zigzag
    const dataBits = [];
    for (const cw of codewords) {
      for (let i = 7; i >= 0; i--) dataBits.push((cw >> i) & 1);
    }
    let idx = 0;
    let upward = true;
    for (let col = n - 1; col >= 1; col -= 2) {
      if (col === 6) col--;
      for (let step = 0; step < n; step++) {
        const r = upward ? n - 1 - step : step;
        for (let dc = 0; dc < 2; dc++) {
          const c = col - dc;
          if (!isFunc[r][c]) {
            const bit = idx < dataBits.length ? dataBits[idx++] : 0;
            // Apply Mask 0: (r + c) % 2 === 0
            mod[r][c] = (bit ^ ((r + c) % 2 === 0 ? 1 : 0)) === 1;
          }
        }
      }
      upward = !upward;
    }

    // Format info for ECC L (01) + Mask 0 (000) -> 0b111011111000100 (0x77C4)
    const fmt = 0x77c4;
    for (let i = 0; i < 6; i++) setFunc(8, i, (fmt >> (14 - i)) & 1);
    setFunc(8, 7, (fmt >> 8) & 1);
    setFunc(8, 8, (fmt >> 7) & 1);
    setFunc(7, 8, (fmt >> 6) & 1);
    for (let i = 0; i < 6; i++) setFunc(5 - i, 8, (fmt >> (5 - i)) & 1);

    for (let i = 0; i < 7; i++) setFunc(n - 1 - i, 8, (fmt >> (14 - i)) & 1);
    for (let i = 0; i < 8; i++) setFunc(8, n - 8 + i, (fmt >> (7 - i)) & 1);

    return { size: n, modules: mod };
  }

  function renderQrSvg(container, text) {
    if (!container) return;
    const qr = encodeQr(text);
    if (!qr) return;

    const ns = "http://www.w3.org/2000/svg";
    const quiet = 2;
    const total = qr.size + quiet * 2;
    const svg = document.createElementNS(ns, "svg");
    svg.setAttribute("viewBox", `0 0 ${total} ${total}`);
    svg.setAttribute("width", "168");
    svg.setAttribute("height", "168");
    svg.setAttribute("role", "img");
    svg.setAttribute("aria-label", `QR code for ${text}`);
    svg.classList.add("qr-svg");

    const bg = document.createElementNS(ns, "rect");
    bg.setAttribute("width", String(total));
    bg.setAttribute("height", String(total));
    bg.setAttribute("fill", "#FFFFFF");
    bg.setAttribute("rx", "1");
    svg.appendChild(bg);

    let d = "";
    for (let r = 0; r < qr.size; r++) {
      for (let c = 0; c < qr.size; c++) {
        if (qr.modules[r][c]) {
          d += `M${c + quiet},${r + quiet}h1v1h-1z`;
        }
      }
    }
    const path = document.createElementNS(ns, "path");
    path.setAttribute("d", d);
    path.setAttribute("fill", "#0B1220");
    svg.appendChild(path);

    container.textContent = "";
    container.appendChild(svg);
  }

  window.AbacusQR = { render: renderQrSvg };
})();
