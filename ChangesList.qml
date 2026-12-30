import QtQuick
import qs.Commons
import qs.Ui
import "Model.js" as Model

// The changed files in the groups of the Changes list, and the box to commit what is staged.
Item {
  id: root

  property var repo: null
  property int cursor: 0
  readonly property bool typing: message.activeFocus
  readonly property var groups: Model.groupedFiles(repo)
  // Header rows and file rows in one list; the cursor counts the file rows only.
  readonly property var rows: {
    var out = []
    var file = 0
    for (var g = 0; g < groups.length; g++) {
      out.push({ header: true, label: groups[g].label, key: groups[g].key, count: groups[g].rows.length })
      for (var r = 0; r < groups[g].rows.length; r++) out.push({ header: false, file: groups[g].rows[r], at: file++ })
    }
    return out
  }
  readonly property int count: repo ? repo.files.length : 0
  readonly property var current: {
    for (var i = 0; i < rows.length; i++) if (!rows[i].header && rows[i].at === cursor) return rows[i].file
    return null
  }
  property bool amending: false
  property alias draft: message.text
  readonly property string reason: Model.commitReason(repo, message.text, amending)
  signal run(var argv)
  signal show(var argv)
  signal menuRequested(var entries, real top, real bottom)
  onCountChanged: if (cursor >= count) cursor = Math.max(0, count - 1)
  onCursorChanged: { var at = rowIndex(); if (at >= 0) view.positionViewAtIndex(at, ListView.Contain) }
  signal leave()

  function open() { if (repo) root.show(Model.noticeArgs("changes", repo.path)) }
  // The place of the cursor among the rows, which hold the group headings too.
  function rowIndex() {
    for (var i = 0; i < rows.length; i++) if (!rows[i].header && rows[i].at === cursor) return i
    return -1
  }
  // The menu of the file under the cursor, under `item`, the row it is in.
  function openMenuAt(item) {
    var entries = Model.fileMenu(current, repo)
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
  function stage(on) {
    if (!repo || !current) return
    if (on && current.group === "staged") return
    if (!on && current.group !== "staged") return
    root.run(Model.stageArgs(repo.path, current.path, on))
  }
  function toggle() {
    if (!current) return
    root.run(Model.stageArgs(repo.path, current.path, current.group !== "staged"))
  }
  function stageAll(on) { if (repo) root.run(Model.stageArgs(repo.path, "", on)) }
  function focusMessage() { message.forceActiveFocus() }
  function commit() {
    if (!repo || reason !== "") return
    root.run(Model.commitArgs(repo.path, message.text, amending))
    message.text = ""
    amending = false
  }

  Tones { id: pal }

  Text {
    visible: root.count === 0
    anchors.horizontalCenter: parent.horizontalCenter
    y: Style.space(40)
    textFormat: Text.PlainText
    text: !root.repo ? Model.tr("No repository is open in Git Atlas") : Model.tr("Nothing changed")
    color: pal.dim
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  ListView {
    id: view
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: box.top
    anchors.bottomMargin: Style.space(8)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: root.rows

    delegate: Item {
      id: cell
      required property var modelData
      width: view.width
      height: modelData.header ? Style.space(28) : Style.space(26)

      Row {
        visible: modelData.header
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(8)
        Text {
          textFormat: Text.PlainText
          text: modelData.header ? modelData.label.toUpperCase() : ""
          color: pal.dim
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          font.letterSpacing: 1
          font.bold: true
        }
        Text {
          textFormat: Text.PlainText
          text: modelData.header ? String(modelData.count) : ""
          color: pal.faint
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }
      Chip {
        visible: modelData.header && modelData.key !== "conflicted"
        anchors.right: parent.right
        anchors.rightMargin: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        text: modelData.key === "staged" ? Model.tr("Unstage all") : Model.tr("Stage all")
        onClicked: root.stageAll(modelData.key !== "staged")
      }

      ListRow {
        objectName: "fileRow"
        visible: !modelData.header
        anchors.fill: parent
        height: parent.height
        selected: !modelData.header && modelData.at === root.cursor
        onClicked: if (!modelData.header) { root.cursor = modelData.at; root.open() }
        onMenuRequested: if (!modelData.header) { root.cursor = modelData.at; root.openMenuAt(cell) }

        Text {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(12)
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(14)
          textFormat: Text.PlainText
          text: modelData.header ? "" : modelData.file.status
          color: modelData.header ? pal.dim : (modelData.file.group === "conflicted" ? pal.alert : (modelData.file.status === "D" ? pal.alert : (modelData.file.status === "A" || modelData.file.status === "?" ? pal.ok : pal.running)))
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }
        Text {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(34)
          anchors.right: numbers.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.header ? "" : modelData.file.path
          elide: Text.ElideMiddle
          color: pal.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
        Row {
          id: numbers
          anchors.right: toggle.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(6)
          Text {
            visible: !modelData.header && modelData.file.additions > 0
            textFormat: Text.PlainText
            text: modelData.header ? "" : "+" + modelData.file.additions
            color: pal.ok
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
          Text {
            visible: !modelData.header && modelData.file.deletions > 0
            textFormat: Text.PlainText
            text: modelData.header ? "" : "−" + modelData.file.deletions
            color: pal.alert
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
        }
        Chip {
          id: toggle
          anchors.right: parent.right
          anchors.rightMargin: Style.space(6)
          anchors.verticalCenter: parent.verticalCenter
          text: !modelData.header && modelData.file.group === "staged" ? Model.tr("Unstage") : Model.tr("Stage")
          onClicked: if (!modelData.header) root.run(Model.stageArgs(root.repo.path, modelData.file.path, modelData.file.group !== "staged"))
        }
      }
    }
  }

  Column {
    id: box
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    spacing: Style.space(6)

    Row {
      width: parent.width
      spacing: Style.space(8)
      TextField {
        id: message
        width: parent.width - commitButton.width - Style.space(8)
        foreground: pal.text
        font.family: Style.font.family
        placeholderText: root.amending ? Model.tr("Keep the message, or write a new one") : Model.tr("Commit message")
        maximumLength: 2000
        Keys.onEscapePressed: root.leave()
        onAccepted: root.commit()
      }
      Button {
        id: commitButton
        text: root.amending ? Model.tr("Amend") : Model.tr("Commit")
        enabled: root.reason === ""
        onClicked: root.commit()
      }
    }
    Row {
      width: parent.width
      spacing: Style.space(10)
      Chip {
        id: amend
        strong: root.amending
        tint: pal.accent
        text: root.repo && root.repo.headHash ? Model.tr("Amend {hash}", { hash: root.repo.headHash.slice(0, 7) }) : Model.tr("Amend")
        onClicked: root.amending = !root.amending
      }
      Text {
        width: parent.width - amend.width - Style.space(10)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.repo && root.repo.failure ? root.repo.failure : (message.text.trim() === "" && !root.amending ? "" : root.reason)
        elide: Text.ElideRight
        color: root.repo && root.repo.failure ? pal.alert : pal.dim
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
}
