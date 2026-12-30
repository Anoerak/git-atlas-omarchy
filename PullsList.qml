import QtQuick
import qs.Commons
import "Model.js" as Model

// The pull requests that wait for my review and mine, as the app's table groups them.
Item {
  id: root

  property var feed: null
  property int cursor: 0
  readonly property var rows: {
    var out = []
    var at = 0
    var groups = [{ key: "review", label: Model.tr("Waiting for my review") }, { key: "mine", label: Model.tr("My pull requests") }]
    for (var g = 0; g < groups.length; g++) {
      var found = feed ? feed.pulls.filter(function (pull) { return pull.section === groups[g].key }) : []
      if (!found.length) continue
      out.push({ header: true, label: groups[g].label, count: found.length })
      for (var i = 0; i < found.length; i++) out.push({ header: false, pull: found[i], at: at++ })
    }
    return out
  }
  readonly property int count: feed ? feed.pulls.length : 0
  readonly property var current: {
    for (var i = 0; i < rows.length; i++) if (!rows[i].header && rows[i].at === cursor) return rows[i].pull
    return null
  }
  signal run(var argv)
  signal show(var argv)
  signal menuRequested(var entries, real top, real bottom)
  onCountChanged: if (cursor >= count) cursor = Math.max(0, count - 1)
  onCursorChanged: { var at = rowIndex(); if (at >= 0) view.positionViewAtIndex(at, ListView.Contain) }

  function open() { if (current) root.show(Model.noticeArgs("pull", current.url)) }
  // The place of the cursor among the rows, which hold the headings too.
  function rowIndex() {
    for (var i = 0; i < rows.length; i++) if (!rows[i].header && rows[i].at === cursor) return i
    return -1
  }
  // The menu of the pull request under the cursor, under `item`, the row it is in.
  function openMenuAt(item) {
    var entries = Model.pullMenu(current)
    if (!item || !entries.length) return
    var top = item.mapToItem(root, 0, 0).y
    root.menuRequested(entries, top, top + item.height)
  }
  function openMenu() {
    var at = rowIndex()
    if (at < 0) return
    view.positionViewAtIndex(at, ListView.Contain)
    view.forceLayout()
    openMenuAt(view.itemAtIndex(at))
  }

  Tones { id: pal }

  Text {
    visible: root.count === 0
    anchors.horizontalCenter: parent.horizontalCenter
    y: Style.space(40)
    textFormat: Text.PlainText
    text: !root.feed ? "" : (root.feed.signedIn ? Model.tr("No pull requests need you") : Model.tr("Sign in to GitHub in Git Atlas"))
    color: pal.dim
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  ListView {
    id: view
    anchors.fill: parent
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: root.rows

    delegate: Item {
      id: cell
      required property var modelData
      width: view.width
      height: modelData.header ? Style.space(28) : Style.space(32)

      Text {
        visible: modelData.header
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: modelData.header ? modelData.label.toUpperCase() + "  " + modelData.count : ""
        color: pal.dim
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.letterSpacing: 1
        font.bold: true
      }

      ListRow {
        id: line
        objectName: "pullRow"
        visible: !modelData.header
        anchors.fill: parent
        height: parent.height
        selected: !modelData.header && modelData.at === root.cursor
        // What each part is, in words, made when the row is.
        readonly property var tips: modelData.header ? null : Model.pullTips(modelData.pull, Date.now())
        onClicked: if (!modelData.header) { root.cursor = modelData.at; root.open() }
        onMenuRequested: if (!modelData.header) { root.cursor = modelData.at; root.openMenuAt(cell) }

        Item {
          id: checkSlot
          anchors.left: parent.left
          width: Style.space(30)
          height: parent.height
          Icon {
            objectName: "pulls-checks-icon"
            anchors.centerIn: parent
            name: modelData.header ? "dotted" : Model.checksIcon(modelData.pull.checks)
            size: Style.space(13)
            color: modelData.header ? pal.dim : (modelData.pull.checks === "failure" ? pal.alert : (modelData.pull.checks === "pending" ? pal.running : (modelData.pull.checks === "success" ? pal.ok : pal.faint)))
          }
          Tip { objectName: "pulls-checks"; text: line.tips ? line.tips.checks : "" }
        }
        Text {
          id: number
          anchors.left: checkSlot.right
          anchors.leftMargin: Style.space(2)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.header ? "" : "#" + modelData.pull.number
          color: pal.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          Tip { objectName: "pulls-number"; text: line.tips ? line.tips.number : "" }
        }
        Text {
          anchors.left: number.right
          anchors.leftMargin: Style.space(8)
          anchors.right: meta.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.header ? "" : modelData.pull.title
          elide: Text.ElideRight
          color: pal.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          Tip { objectName: "pulls-title"; text: line.tips ? line.tips.title : "" }
        }
        Text {
          id: meta
          anchors.right: parent.right
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.header ? "" : modelData.pull.repo.split("/").pop() + " · " + modelData.pull.author
          color: pal.dim
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          Tip { objectName: "pulls-meta"; text: line.tips ? line.tips.meta : "" }
        }
      }
    }
  }
}
