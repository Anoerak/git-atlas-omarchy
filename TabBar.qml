import QtQuick
import qs.Commons
import qs.Commons as Commons

// The tabs of the card with the number each one waits on.
Row {
  id: root

  property var tabs: []
  property string current: ""
  signal picked(string name)

  spacing: Style.space(4)
  Tones { id: pal }

  Repeater {
    model: root.tabs
    delegate: Rectangle {
      required property var modelData
      readonly property bool on: modelData.name === root.current
      height: Style.space(28)
      width: label.implicitWidth + (badge.visible ? badge.width + Style.space(6) : 0) + Style.space(22)
      radius: Style.space(6)
      color: on ? pal.hover : (hover.hovered ? pal.wash : "transparent")
      border.width: on ? 1 : 0
      border.color: pal.line

      Row {
        anchors.centerIn: parent
        spacing: Style.space(6)
        Text {
          id: label
          textFormat: Text.PlainText
          text: modelData.label !== undefined ? modelData.label : modelData.name
          color: on ? pal.text : pal.dim
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: on
        }
        CountDot {
          id: badge
          visible: modelData.badge > 0
          anchors.verticalCenter: parent.verticalCenter
          value: modelData.badge > 99 ? "99+" : String(modelData.badge)
          color: pal.accent
          ink: Commons.Color.background
        }
      }

      HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
      TapHandler { onTapped: root.picked(modelData.name) }
    }
  }
}
