/* Tactile 5-Rod Interactive Japanese Soroban SVG Demo */
(function () {
  "use strict";

  const SVG_NS = "http://www.w3.org/2000/svg";
  const ROD_COUNT = 5;
  const ROD_SPACING = 68;
  const BOARD_X = 24;
  const BOARD_W = ROD_SPACING * ROD_COUNT + 24;
  const BOARD_H = 228;
  const BEAM_Y = 74;
  const BEAM_H = 12;

  const HEAVEN_OFF_Y = 26;
  const HEAVEN_ON_Y = 55;
  const EARTH_STEP = 28;
  const EARTH_ON_BASE = BEAM_Y + BEAM_H + 17;
  const EARTH_OFF_GAP = 16;

  function el(tag, attrs, parent) {
    const node = document.createElementNS(SVG_NS, tag);
    if (attrs) {
      for (const [k, v] of Object.entries(attrs)) {
        node.setAttribute(k, String(v));
      }
    }
    if (parent) parent.appendChild(node);
    return node;
  }

  function makeBeadPath(cx, cy, rx, ry) {
    const inset = rx * 0.44;
    return (
      `M ${cx - rx} ${cy} ` +
      `L ${cx - inset} ${cy - ry} ` +
      `L ${cx + inset} ${cy - ry} ` +
      `L ${cx + rx} ${cy} ` +
      `L ${cx + inset} ${cy + ry} ` +
      `L ${cx - inset} ${cy + ry} Z`
    );
  }

  function initSorobanDemo() {
    const host = document.getElementById("mini-soroban-mount");
    const readout = document.getElementById("mini-soroban-value");
    if (!host) return;

    // digits[0] = ten-thousands, digits[4] = ones
    const state = {
      heaven: [false, false, false, false, false],
      earth: [0, 0, 0, 0, 0], // 0..4 active beads touching beam
    };

    const svg = el("svg", {
      viewBox: `0 0 ${BOARD_W + BOARD_X * 2} ${BOARD_H}`,
      class: "mini-soroban-svg",
      role: "application",
      "aria-label": "Interactive 5-rod Japanese Soroban",
    });

    const defs = el("defs", {}, svg);
    const frameGrad = el("linearGradient", { id: "sbFrame", x1: "0", y1: "0", x2: "0", y2: "1" }, defs);
    el("stop", { offset: "0%", "stop-color": "#26324B" }, frameGrad);
    el("stop", { offset: "100%", "stop-color": "#0F172A" }, frameGrad);

    const backingGrad = el("linearGradient", { id: "sbBack", x1: "0", y1: "0", x2: "0", y2: "1" }, defs);
    el("stop", { offset: "0%", "stop-color": "#111A2E" }, backingGrad);
    el("stop", { offset: "100%", "stop-color": "#0A101E" }, backingGrad);

    const activeGrad = el("linearGradient", { id: "sbActive", x1: "0", y1: "0", x2: "0", y2: "1" }, defs);
    el("stop", { offset: "0%", "stop-color": "#FFE082" }, activeGrad);
    el("stop", { offset: "50%", "stop-color": "#F4B942" }, activeGrad);
    el("stop", { offset: "100%", "stop-color": "#B87D14" }, activeGrad);

    const idleGrad = el("linearGradient", { id: "sbIdle", x1: "0", y1: "0", x2: "0", y2: "1" }, defs);
    el("stop", { offset: "0%", "stop-color": "#4F6282" }, idleGrad);
    el("stop", { offset: "50%", "stop-color": "#33415C" }, idleGrad);
    el("stop", { offset: "100%", "stop-color": "#1E293B" }, idleGrad);

    const rodGrad = el("linearGradient", { id: "sbRod", x1: "0", y1: "0", x2: "1", y2: "0" }, defs);
    el("stop", { offset: "0%", "stop-color": "#64748B" }, rodGrad);
    el("stop", { offset: "45%", "stop-color": "#CBD5E1" }, rodGrad);
    el("stop", { offset: "100%", "stop-color": "#475569" }, rodGrad);

    // Outer frame & inner recessed backing
    el("rect", {
      x: 10,
      y: 6,
      width: BOARD_W + 28,
      height: BOARD_H - 12,
      rx: 20,
      fill: "url(#sbFrame)",
      stroke: "rgba(244,185,66,0.42)",
      "stroke-width": 2,
    }, svg);

    el("rect", {
      x: 22,
      y: 16,
      width: BOARD_W + 4,
      height: BOARD_H - 32,
      rx: 12,
      fill: "url(#sbBack)",
      stroke: "rgba(255,255,255,0.06)",
      "stroke-width": 1,
    }, svg);

    const rodNodes = [];

    for (let r = 0; r < ROD_COUNT; r++) {
      const cx = BOARD_X + 14 + r * ROD_SPACING + ROD_SPACING / 2;
      el("rect", {
        x: cx - 3,
        y: 17,
        width: 6,
        height: BOARD_H - 34,
        rx: 3,
        fill: "url(#sbRod)",
      }, svg);

      const hGroup = el("g", {
        class: "sb-bead",
        tabindex: "0",
        role: "button",
        "aria-label": `Rod ${ROD_COUNT - r} heaven bead (5)`,
      }, svg);
      el("path", {
        d: makeBeadPath(cx, 0, 26, 13),
        fill: "url(#sbIdle)",
        stroke: "rgba(0,0,0,0.45)",
        "stroke-width": 1.2,
      }, hGroup);
      el("ellipse", {
        cx,
        cy: -5,
        rx: 10,
        ry: 2.5,
        fill: "rgba(255,255,255,0.22)",
        "pointer-events": "none",
      }, hGroup);

      const toggleHeaven = () => {
        state.heaven[r] = !state.heaven[r];
        render();
      };
      hGroup.addEventListener("click", toggleHeaven);
      hGroup.addEventListener("keydown", (e) => {
        if (e.key === "Enter" || e.key === " ") {
          e.preventDefault();
          toggleHeaven();
        }
      });

      const eGroups = [];
      for (let i = 0; i < 4; i++) {
        const g = el("g", {
          class: "sb-bead",
          tabindex: "0",
          role: "button",
          "aria-label": `Rod ${ROD_COUNT - r} earth bead ${i + 1}`,
        }, svg);
        el("path", {
          d: makeBeadPath(cx, 0, 26, 12.5),
          fill: "url(#sbIdle)",
          stroke: "rgba(0,0,0,0.45)",
          "stroke-width": 1.2,
        }, g);
        el("ellipse", {
          cx,
          cy: -4.5,
          rx: 10,
          ry: 2.2,
          fill: "rgba(255,255,255,0.22)",
          "pointer-events": "none",
        }, g);

        const toggleEarth = () => {
          const isActive = i < state.earth[r];
          state.earth[r] = isActive ? i : i + 1;
          render();
        };
        g.addEventListener("click", toggleEarth);
        g.addEventListener("keydown", (e) => {
          if (e.key === "Enter" || e.key === " ") {
            e.preventDefault();
            toggleEarth();
          }
        });
        eGroups.push(g);
      }

      rodNodes.push({ cx, hGroup, eGroups });
    }

    // Beam drawn above rods
    el("rect", {
      x: 18,
      y: BEAM_Y,
      width: BOARD_W + 12,
      height: BEAM_H,
      rx: 4,
      fill: "#1E293B",
      stroke: "rgba(244,185,66,0.35)",
      "stroke-width": 1.2,
    }, svg);

    // Unit dots on ones (r=4) and thousands (r=1)
    [1, 4].forEach((r) => {
      const cx = BOARD_X + 14 + r * ROD_SPACING + ROD_SPACING / 2;
      el("circle", {
        cx,
        cy: BEAM_Y + BEAM_H / 2,
        r: 3.2,
        fill: "#F4B942",
      }, svg);
    });

    function computeValue() {
      let total = 0;
      for (let r = 0; r < ROD_COUNT; r++) {
        const d = (state.heaven[r] ? 5 : 0) + state.earth[r];
        total = total * 10 + d;
      }
      return total;
    }

    function setValue(num) {
      let n = Math.max(0, Math.min(99999, Math.floor(num)));
      for (let r = ROD_COUNT - 1; r >= 0; r--) {
        const d = n % 10;
        n = Math.floor(n / 10);
        state.heaven[r] = d >= 5;
        state.earth[r] = d % 5;
      }
      render();
    }

    function render() {
      for (let r = 0; r < ROD_COUNT; r++) {
        const node = rodNodes[r];
        const hy = state.heaven[r] ? HEAVEN_ON_Y : HEAVEN_OFF_Y;
        node.hGroup.style.transform = `translateY(${hy}px)`;
        node.hGroup.firstChild.setAttribute(
          "fill",
          state.heaven[r] ? "url(#sbActive)" : "url(#sbIdle)"
        );

        const activeCount = state.earth[r];
        for (let i = 0; i < 4; i++) {
          const isAct = i < activeCount;
          const ey = isAct
            ? EARTH_ON_BASE + i * EARTH_STEP
            : EARTH_ON_BASE + i * EARTH_STEP + EARTH_OFF_GAP;
          node.eGroups[i].style.transform = `translateY(${ey}px)`;
          node.eGroups[i].firstChild.setAttribute(
            "fill",
            isAct ? "url(#sbActive)" : "url(#sbIdle)"
          );
        }
      }
      if (readout) {
        readout.textContent = computeValue().toLocaleString("en-US");
      }
    }

    host.textContent = "";
    host.appendChild(svg);

    // Preset controls
    document.querySelectorAll("[data-soroban-preset]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const action = btn.getAttribute("data-soroban-preset");
        if (action === "clear") setValue(0);
        else if (action === "2027") setValue(2027);
        else if (action === "add58") setValue((computeValue() + 58) % 100000);
      });
    });

    setValue(2027);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", initSorobanDemo);
  } else {
    initSorobanDemo();
  }
})();
