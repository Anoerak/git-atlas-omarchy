.pragma library

// The icons of the widget as SVG paths on a 24 by 24 square, drawn with a 2 wide round stroke, as the app's own icons are.

function circle(cx, cy, r) {
  return "M" + (cx - r) + " " + cy + "a" + r + " " + r + " 0 1 0 " + 2 * r + " 0a" + r + " " + r + " 0 1 0 " + -2 * r + " 0"
}

var PATHS = {
  app: circle(7, 6, 2.2) + circle(7, 18, 2.2) + circle(17, 9, 2.2) + "M7 8.2v7.6M17 11.2c0 3.2-3 4.4-7 4.9",
  operation: circle(6, 6, 3) + circle(6, 18, 3) + circle(18, 18, 3) + "M6 9v6M18 15v-5a4 4 0 0 0-4-4h-3M13 3l-3 3 3 3",
  checks: "M12 3a9 9 0 1 1-9 9",
  passed: circle(12, 12, 9) + "M8 12.4l2.8 2.8L16 9.6",
  failed: circle(12, 12, 9) + "M9.2 9.2l5.6 5.6M14.8 9.2l-5.6 5.6",
  dotted: "M12 3h.6M18.4 5.6h.6M21 12h-.6M18.4 18.4h.6M12 21h.6M5.6 18.4h.6M3 12h.6M5.6 5.6h.6",
  push: "M12 19V5M5 12l7-7 7 7",
  pull: "M12 5v14M5 12l7 7 7-7",
  fetch: "M20 12a8 8 0 0 1-14 5.3M4 12a8 8 0 0 1 14-5.3M18 3v4h-4M6 21v-4h4",
  review: circle(12, 8, 4) + "M4 21c0-4.2 3.6-6.5 8-6.5s8 2.3 8 6.5",
  merged: circle(18, 18, 3) + circle(6, 6, 3) + "M6 21V9a9 9 0 0 0 9 9",
  more: circle(5, 12, 1) + circle(12, 12, 1) + circle(19, 12, 1),
  window: "M4 5h16v14H4zM4 9h16",
  check: "M5 12.5l4.5 4.5L19 7.5",
  mute: "M4 4l16 16M9 5.5A4 4 0 0 1 16 8v3M6 8v5l-2 3h12M10 19a2 2 0 0 0 4 0"
}

function path(name) {
  return PATHS[name] !== undefined ? PATHS[name] : PATHS.app
}

if (typeof module !== "undefined") module.exports = { path: path, PATHS: PATHS }
