import QtQuick
import qs.Commons
import qs.Ui

// A tooltip for the item it sits in. Declare it inside that item: after the pointer has rested on the item for a moment, the text shows
// just under it, and it goes when the pointer leaves. An empty text shows nothing. It takes no clicks, so the item keeps them.
Item {
  id: root

  property string text: ""
  // Held open whatever the pointer does: for the offscreen runs, which have no pointer.
  property bool pinned: false
  property bool rested: false

  anchors.fill: parent

  HoverHandler { id: hover }
  Timer {
    interval: 450
    running: hover.hovered && root.text !== ""
    onTriggered: root.rested = true
  }
  Connections {
    target: hover
    function onHoveredChanged() { if (!hover.hovered) root.rested = false }
  }

  PanelToolTip {
    visible: root.text !== "" && (root.pinned || (hover.hovered && root.rested))
    text: root.text
    delay: 0
    margins: Style.space(4)
    width: Math.min(implicitWidth, Style.space(300))
    x: (root.width - width) / 2
    y: root.height + Style.space(4)
  }
}
