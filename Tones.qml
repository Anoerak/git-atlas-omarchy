import QtQuick
import qs.Commons as Commons

// The colours of the widget, all from the theme. The text colour is the bar's in the bar and the popup's in the card.
QtObject {
  property color text: Commons.Color.popups.text
  readonly property color dim: Qt.darker(text, 1.45)
  readonly property color faint: Qt.darker(text, 2.1)
  readonly property color accent: Commons.Color.accent
  readonly property color alert: Commons.Color.urgent
  readonly property color running: Commons.Color.warning
  // The theme has no green; a merged pull request gets a soft one that reads on a dark and a light ground.
  readonly property color ok: Qt.hsla(0.33, 0.42, 0.62, 1)
  readonly property color muted: Commons.Color.muted
  readonly property color ground: Commons.Color.popups.background
  readonly property color line: Qt.rgba(text.r, text.g, text.b, 0.16)
  readonly property color wash: Qt.rgba(text.r, text.g, text.b, 0.06)
  readonly property color hover: Qt.rgba(text.r, text.g, text.b, 0.1)

  function tint(name) {
    return name === "alert" ? alert : name === "running" ? running : name === "success" ? ok : accent
  }
}
