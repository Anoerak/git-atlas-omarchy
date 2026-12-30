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
  // Moves on every half minute so that a feed that stopped being written is noticed. The same tick reads the file again: a FileView
  // watches the target of a link and does not see the link itself replaced, and it is also deaf when the system runs out of watches.
  property int pollMs: 30000
  property double now: Date.now()
  readonly property bool live: preview ? true : Model.isLive(feed, now)
  readonly property var view: Model.barState(feed, live)
  // A change that came while a read was running: read again when it ends.
  property bool again: false

  function reread() {
    if (preview) return
    if (reader.running) again = true
    else reader.running = true
  }

  // Only watches. A FileView has no size limit, so it never loads the file: Model.feedReadCommand does, within one.
  FileView {
    path: root.path
    watchChanges: true
    preload: false
    printErrors: false
    onFileChanged: root.reread()
  }

  Process {
    id: reader
    command: Model.feedReadCommand(root.path)
    stdout: StdioCollector {
      onStreamFinished: root.read = Model.readFeed(data.byteLength, text)
    }
    onExited: {
      if (!root.again) return
      root.again = false
      running = true
    }
  }

  Component.onCompleted: reread()
  onPathChanged: Qt.callLater(reread)
  onPreviewChanged: Qt.callLater(reread)

  Timer {
    interval: root.pollMs
    repeat: true
    running: !root.preview
    onTriggered: {
      root.now = Date.now()
      root.reread()
    }
  }
}
