import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

// The small menu of the card: what the app's own menu offers that does not belong to a tab.
Rectangle {
  id: root

  readonly property var entries: [
    { name: "settings", label: Model.tr("Settings") },
    { name: "repository", label: Model.tr("Open Repository…") },
    { name: "app", label: Model.tr("Open Git Atlas") },
    { name: "quit", label: Model.tr("Quit Git Atlas") }
  ]
  signal picked(string name)

  width: Style.space(190)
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
      delegate: ListRow {
        required property var modelData
        width: column.width
        height: Style.space(28)
        onClicked: root.picked(modelData.name)
        Text {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.label
          color: pal.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
      }
    }
  }
}
