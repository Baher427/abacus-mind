/* Abacus Mind — CSP-compliant frontend protection deterrents */
(function () {
  "use strict";

  function isEditable(target) {
    if (!target || !target.tagName) return false;
    const tag = target.tagName.toLowerCase();
    return tag === "input" || tag === "textarea" || target.isContentEditable;
  }

  document.addEventListener(
    "contextmenu",
    function (e) {
      if (!isEditable(e.target)) e.preventDefault();
    },
    false
  );

  ["copy", "cut", "dragstart"].forEach(function (evtName) {
    document.addEventListener(
      evtName,
      function (e) {
        if (!isEditable(e.target)) e.preventDefault();
      },
      false
    );
  });

  document.addEventListener(
    "selectstart",
    function (e) {
      if (!isEditable(e.target)) e.preventDefault();
    },
    false
  );

  document.addEventListener(
    "keydown",
    function (e) {
      const key = (e.key || "").toUpperCase();
      const ctrlOrMeta = e.ctrlKey || e.metaKey;
      const blocked =
        key === "F12" ||
        (ctrlOrMeta && e.shiftKey && (key === "I" || key === "J" || key === "C")) ||
        (ctrlOrMeta && (key === "U" || key === "S"));
      if (blocked) {
        e.preventDefault();
        e.stopPropagation();
      }
    },
    false
  );
})();
