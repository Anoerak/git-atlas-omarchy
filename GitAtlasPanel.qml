import QtQuick
import qs.Commons
import qs.Ui

// The card, as a panel that hangs under the widget and takes the keyboard while it is open.
KeyboardPanel {
  id: panel

  // The widget this panel hangs from; set once the panel is loaded.
  property Item host: null
  readonly property var feed: host ? host.atlasFeed : null
  readonly property bool live: host ? host.atlasLive : false

  anchorItem: host
  bar: host ? host.bar : null
  owner: host
  open: host ? host.popupOpen : false
  centerOnBar: false
  focusTarget: panel.loadedContent
  contentWidth: panel.fittedContentWidth(Style.space(600))
  contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

  content: Card {
    anchors.fill: parent
    feed: panel.feed
    live: panel.live
    onRun: function(argv) { Util.execArgv(argv) }
    onDismissed: panel.close()
  }
}
