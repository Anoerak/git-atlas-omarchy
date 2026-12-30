import QtQuick
import qs.Commons
import qs.Commons as Commons

// The menu of a row of a list, drawn inside the card. Up and down move over the entries, Return runs the one under the cursor; the
// pointer moves the cursor and a click runs the entry.
Rectangle {
  id: root

  property var entries: []
  property int cursor: 0
  signal picked(var entry)

  function selectable(i) { return i >= 0 && i < entries.length && !entries[i].separator }
  function first() {
    for (var i = 0; i < entries.length; i++) if (selectable(i)) return i
    return -1
  }
  // Stops at the ends, as the lists do, and steps over a separator.
  function move(step) {
    for (var at = cursor + step; at >= 0 && at < entries.length; at += step) {
      if (selectable(at)) { cursor = at; return }
    }
  }
  function pick() { if (selectable(cursor)) picked(entries[cursor]) }
  onEntriesChanged: cursor = first()

  width: Style.space(210)
  height: column.implicitHeight + Style.space(8)
  radius: Style.space(7)
  color: Qt.rgba(Commons.Color.background.r, Commons.Color.background.g, Commons.Color.background.b, 0.98)
  border.width: 1
  border.color: pal.line

  Tones { id: pal }

  Column {
    id: column
    anchors.fill: parent
    anchors.margins: Style.space(4)
    Repeater {
      model: root.entries
      delegate: Item {
        required property var modelData
        required property int index
        width: column.width
        height: modelData.separator ? Style.space(9) : Style.space(28)

        Rectangle {
          visible: modelData.separator === true
          anchors.verticalCenter: parent.verticalCenter
          x: Style.space(6)
          width: parent.width - Style.space(12)
          height: 1
          color: pal.line
        }
        ListRow {
          objectName: "rowMenuEntry"
          visible: modelData.separator !== true
          anchors.fill: parent
          selected: index === root.cursor
          onHoveredChanged: if (hovered && root.selectable(index)) root.cursor = index
          onClicked: if (root.selectable(index)) root.picked(modelData)
          Text {
            anchors.left: parent.left
            anchors.leftMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: modelData.label || ""
            color: pal.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
        }
      }
    }
  }
}
