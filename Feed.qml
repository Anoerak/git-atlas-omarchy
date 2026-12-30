import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

// The feed the app writes, read whenever it changes. `feed` is null until a file that is a feed has been read.
Item {
  id: root
  visible: false

  // For `omarchy agent look plugin --set preview=...`: a feed to show without the app.
  property var preview: null
  // The same place the app writes to: $XDG_STATE_HOME or ~/.local/state.
  property string path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/git-atlas/feed.json"
  property var read: null
  readonly property var feed: preview ? Model.parseFeed(JSON.stringify(preview)) : read
  // Moves on every half minute so that a feed that stopped being written is noticed.
  property double now: Date.now()
  readonly property bool live: preview ? true : Model.isLive(feed, now)
  readonly property var view: Model.barState(feed, live)

  FileView {
    path: root.path
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.read = Model.parseFeed(text())
    onLoadFailed: root.read = null
  }

  Timer {
    interval: 30000
    repeat: true
    running: !root.preview
    onTriggered: root.now = Date.now()
  }
}
