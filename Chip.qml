import QtQuick
import qs.Commons

// A small pill: an optional icon and a short text, in a tint.
Rectangle {
  id: root

  property string icon: ""
  property string text: ""
  property string count: ""
  property color tint: pal.dim
  property bool strong: false
  // A width the whole chip must stay within; a longer text is cut, and with `rolls` off it loses its start, the end of a branch name being the part that tells them apart.
  property real limit: 0
  // A text that is cut in the middle at rest, and while the pointer is over the chip shows whole and rolls sideways to its end, then back.
  property bool rolls: false
  property real rollAt: 0
  // Tooltips: `tip` for the chip as a whole, or one for each of its parts. Not both, or two would show at once.
  property string tip: ""
  property string iconTip: ""
  property string countTip: ""
  property string textTip: ""
  signal clicked()

  // What is left for the text once the icon, the count and the padding have their share. Zero means no limit.
  readonly property real room: limit > 0 ? Math.max(0, limit - Style.space(16) - (icon !== "" ? Style.space(13) + Style.space(6) : 0) - (count !== "" ? countText.implicitWidth + Style.space(6) : 0)) : 0

  implicitHeight: Style.space(22)
  implicitWidth: row.implicitWidth + Style.space(16)
  radius: height / 2
  color: strong ? Qt.rgba(tint.r, tint.g, tint.b, 0.14) : pal.wash
  border.width: 1
  border.color: strong ? Qt.rgba(tint.r, tint.g, tint.b, 0.5) : pal.line

  // Starts the roll, if the text is cut. About 45 pixels a second, and never so fast that it cannot be read.
  function roll() {
    if (!rolls || label.overflow <= 0) return
    rollBack.stop()
    rollOut.to = -label.overflow
    rollOut.duration = Style.duration(Math.max(800, label.overflow / 45 * 1000))
    rollOut.restart()
  }

  function back() {
    rollOut.stop()
    if (rollAt === 0) return
    rollBack.restart()
  }

  Tones { id: pal }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.space(6)
    Icon {
      visible: root.icon !== ""
      anchors.verticalCenter: parent.verticalCenter
      name: root.icon
      size: Style.space(13)
      color: root.tint
      Tip { objectName: "chip-icon-tip"; text: root.iconTip }
    }
    Text {
      id: countText
      visible: root.count !== ""
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.count
      color: root.tint
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: true
      Tip { objectName: "chip-count-tip"; text: root.countTip }
    }
    Item {
      id: label
      visible: root.text !== ""
      anchors.verticalCenter: parent.verticalCenter
      readonly property real overflow: Math.max(0, natural.implicitWidth - width)
      width: root.room > 0 ? Math.min(natural.implicitWidth, root.room) : natural.implicitWidth
      height: natural.implicitHeight
      clip: true
      Tip { objectName: "chip-text-tip"; text: root.textTip }

      // The text as it is, to measure.
      Text {
        id: natural
        visible: false
        textFormat: Text.PlainText
        text: root.text
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      // At rest: cut to the room there is.
      Text {
        width: label.width
        visible: root.rollAt === 0 && !rollOut.running
        elide: root.rolls ? Text.ElideMiddle : Text.ElideLeft
        textFormat: Text.PlainText
        text: root.text
        color: pal.text
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      // Rolling: the whole text, moved along.
      Text {
        visible: !(root.rollAt === 0 && !rollOut.running)
        x: root.rollAt
        textFormat: Text.PlainText
        text: root.text
        color: pal.text
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  NumberAnimation { id: rollOut; target: root; property: "rollAt"; easing.type: Easing.Linear }
  NumberAnimation { id: rollBack; target: root; property: "rollAt"; to: 0; duration: Style.duration(350); easing.type: Easing.OutCubic }
  Timer { id: rollDelay; interval: 350; onTriggered: root.roll() }

  Tip { objectName: "chip-tip"; text: root.tip }
  TapHandler { onTapped: root.clicked() }
  HoverHandler {
    cursorShape: Qt.PointingHandCursor
    onHoveredChanged: {
      if (!root.rolls) return
      if (hovered) rollDelay.restart()
      else { rollDelay.stop(); root.back() }
    }
  }
}
