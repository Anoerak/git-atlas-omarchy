import QtQuick
import qs.Commons
import "Model.js" as Model

// The keys of the tab on show, in one line at the foot of the card.
Item {
  id: root

  property string tab: ""
  property bool away: false
  // A menu of a row is open: its own keys.
  property bool menu: false

  implicitHeight: Style.space(26)
  Tones { id: pal }

  readonly property var keys: ({
    "Graph": Model.tr("↑↓ move · Return open in Git Atlas · . menu · h l tabs · r repository · Esc close"),
    "Changes": Model.tr("↑↓ move · Space stage · a all · c commit · Return open · . menu · h l tabs · Esc close"),
    "Pulls": Model.tr("↑↓ move · Return open · . menu · h l tabs · Esc close"),
    "Inbox": Model.tr("↑↓ move · Return open · d done · m mute · . menu · h l tabs · Esc close")
  })

  Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: pal.line }
  Text {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: 1
    textFormat: Text.PlainText
    text: root.away ? Model.tr("Esc close") : (root.menu ? Model.tr("↑↓ move · Return choose · Esc or . close the menu") : (root.keys[root.tab] || ""))
    elide: Text.ElideRight
    color: pal.faint
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
