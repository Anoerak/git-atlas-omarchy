import QtQuick
import qs.Commons

// A round count. The digits are centred by where their ink is, not by the box of the text, which has room for what they do not use.
Rectangle {
  id: root

  property string value: ""
  property color ink: "black"
  property real size: Style.space(16)

  width: Math.max(size, label.implicitWidth + Style.space(8))
  height: size
  radius: height / 2

  TextMetrics {
    id: metrics
    font: label.font
    text: label.text
  }

  Text {
    id: label
    textFormat: Text.PlainText
    text: root.value
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    x: root.width / 2 - (metrics.tightBoundingRect.x + metrics.tightBoundingRect.width / 2)
    y: root.height / 2 - (baselineOffset + metrics.tightBoundingRect.y + metrics.tightBoundingRect.height / 2)
  }
}
