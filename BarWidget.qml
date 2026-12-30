import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Git Atlas in the bar: at rest an icon and the number of things that need you; while something is going on a pill with the most
// urgent activity and, beside it, the next one. A click opens the card. The app writes what is shown to a file (see Feed.qml).
BarWidget {
  id: root
  moduleName: "anoerak.git-atlas"

  // For `omarchy agent look plugin --set preview=<feed>`: a feed to show without the app, and the card open or closed.
  property var preview: null
  property bool popupOpen: false
  readonly property bool opened: popupOpen

  function open() { popupOpen = true }
  function close() { popupOpen = false }
  function toggle() { popupOpen = !popupOpen }

  readonly property var view: store.view
  readonly property bool away: view.mode === "away"
  readonly property bool pill: view.mode === "pill"
  readonly property color fg: bar ? bar.barForeground : Commons.Color.bar.text
  readonly property string family: bar ? bar.fontFamily : Style.font.family
  readonly property int maxTitle: Style.space(190)

  readonly property bool hidden: view.mode === "hidden"
  visible: !hidden
  implicitHeight: hidden ? 0 : barSize
  implicitWidth: hidden ? 0 : (pill ? pillBox.width : restRow.implicitWidth) + Style.space(16)

  Feed { id: store; preview: root.preview }
  Tones { id: pal; text: root.fg }
  // The plugin's words, set when the bar loads it: the card is made later and finds them there.
  Words { id: words }

  Row {
    id: restRow
    visible: !root.pill
    anchors.centerIn: parent
    spacing: Style.space(6)

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      name: "app"
      size: Style.space(18)
      color: root.away ? pal.muted : (root.view.count > 0 ? root.fg : pal.dim)
    }
    Rectangle {
      visible: !root.away && root.view.count > 0
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(6)
      height: width
      radius: width / 2
      color: pal.accent
    }
    Text {
      objectName: "rest-attention-count"
      visible: !root.away && root.view.count > 0
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: String(root.view.count)
      color: pal.accent
      font.family: root.family
      font.pixelSize: Style.font.body
      font.bold: true
    }
  }

  Rectangle {
    id: pillBox
    visible: root.pill
    anchors.centerIn: parent
    height: Style.space(22)
    width: pillRow.implicitWidth + Style.space(18)
    radius: height / 2
    color: pal.wash
    border.width: 1
    border.color: root.view.alert ? Qt.rgba(pal.alert.r, pal.alert.g, pal.alert.b, 0.5) : pal.line

    Row {
      id: pillRow
      anchors.centerIn: parent
      spacing: Style.space(6)

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.view.left ? root.view.left.icon : "app"
        size: Style.space(14)
        color: root.view.left ? pal.tint(root.view.left.tint) : root.fg
      }
      Text {
        visible: !!root.view.left && root.view.left.count !== ""
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.view.left ? root.view.left.count : ""
        color: root.view.left ? pal.tint(root.view.left.tint) : root.fg
        font.family: root.family
        font.pixelSize: Style.font.body
        font.bold: true
      }
      Item {
        id: clip
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(root.maxTitle, title.implicitWidth)
        height: title.implicitHeight
        clip: true

        Text {
          id: title
          textFormat: Text.PlainText
          text: root.view.text
          color: root.fg
          font.family: root.family
          font.pixelSize: Style.font.body
          property bool needsScroll: implicitWidth > clip.width
          // Paused (full screen, locked, bar hidden) the line is cut with an ellipsis rather than mid-letter.
          width: scroll.running || !needsScroll ? implicitWidth : clip.width
          elide: scroll.running ? Text.ElideNone : Text.ElideRight

          // The scroll redraws the bar at every frame, so it runs only while the bar is on screen and the text does not fit.
          NumberAnimation on x {
            id: scroll
            running: title.needsScroll && root.visible && !!root.bar && !root.bar.barHidden && !root.underFullscreen && !root.bar.sessionLocked
            onRunningChanged: if (!running) title.x = 0
            loops: Animation.Infinite
            duration: Style.duration(Math.max(6000, title.implicitWidth * 25))
            from: clip.width
            to: -title.implicitWidth
          }
        }
      }
      Icon {
        visible: !!root.view.right
        anchors.verticalCenter: parent.verticalCenter
        name: root.view.right ? root.view.right.icon : "app"
        size: Style.space(14)
        color: root.view.right ? pal.tint(root.view.right.tint) : root.fg
      }
      Text {
        visible: !!root.view.right && root.view.right.count !== ""
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.view.right ? root.view.right.count : ""
        color: root.view.right ? pal.tint(root.view.right.tint) : root.fg
        font.family: root.family
        font.pixelSize: Style.font.body
        font.bold: true
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: function(mouse) {
      if (mouse.button === Qt.RightButton) Util.execArgv(Model.startArgs())
      else root.toggle()
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.popupOpen ? "" : Model.tooltip(store.feed, root.view))
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  readonly property var atlasFeed: store.feed
  readonly property bool atlasLive: store.live

  // False only for `omarchy agent look plugin`, which draws offscreen where a layer-shell panel cannot be made. The panel is
  // loaded by name so that a shell without layer shell can still compile this file.
  property bool withPanel: true
  Loader {
    source: root.withPanel ? "GitAtlasPanel.qml" : ""
    onLoaded: item.host = root
  }
}
