import QtQuick
import qs.Commons
import "Model.js" as Model

// The latest commits of the repository, newest first. Opening one shows the graph of that repository in the app.
Item {
  id: root

  property var repo: null
  property int cursor: 0
  property double now: Date.now()
  readonly property int count: repo ? repo.commits.length : 0
  signal run(var argv)
  signal show(var argv)
  signal menuRequested(var entries, real top, real bottom)
  readonly property var current: repo && cursor >= 0 && cursor < repo.commits.length ? repo.commits[cursor] : null
  onCountChanged: if (cursor >= count) cursor = Math.max(0, count - 1)

  function open() { if (repo) root.show(Model.noticeArgs("graph", repo.path)) }
  // The menu of the commit under the cursor, under `item`, the row it is in.
  function openMenuAt(item) {
    var entries = Model.commitMenu(current, repo)
    if (!item || !entries.length) return
    var top = item.mapToItem(root, 0, 0).y
    root.menuRequested(entries, top, top + item.height)
  }
  function openMenu() {
    if (count === 0) return
    view.positionViewAtIndex(cursor, ListView.Contain)
    view.forceLayout()
    openMenuAt(view.itemAtIndex(cursor))
  }

  Tones { id: pal }
  readonly property var lanes: [pal.accent, "#7aa2f7", pal.ok, pal.running, "#c099ff", "#7dcfff"]

  Text {
    visible: root.count === 0
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: root.repo ? Model.tr("No commits yet") : Model.tr("No repository is open in Git Atlas")
    color: pal.dim
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  // The lines of the graph run in a gutter of as many columns as the newest commits use, six at most.
  readonly property real lane: Style.space(11)
  readonly property int columns: {
    var most = 0
    var commits = root.repo ? root.repo.commits : []
    for (var i = 0; i < commits.length; i++) {
      most = Math.max(most, commits[i].column)
      for (var j = 0; j < commits[i].lanes.length; j++) most = Math.max(most, commits[i].lanes[j].from, commits[i].lanes[j].to)
    }
    return Math.min(most, 5) + 1
  }
  readonly property real gutter: columns * lane + Style.space(10)

  ListView {
    id: view
    anchors.fill: parent
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: root.repo ? root.repo.commits : []
    currentIndex: root.cursor
    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

    delegate: ListRow {
      id: row
      objectName: "commitRow"
      required property var modelData
      required property int index
      width: view.width
      selected: index === root.cursor
      onClicked: { root.cursor = index; root.open() }
      onMenuRequested: { root.cursor = index; root.openMenuAt(row) }

      readonly property int shown: Math.min(1, modelData.refs.length)
      readonly property int extra: modelData.refs.length - shown
      // What the subject and the author are, in words, made when the row is.
      readonly property var tips: Model.commitTips(modelData, root.now)
      readonly property real budget: Math.floor(width * 0.38)

      Canvas {
        id: gutter
        x: 0
        width: root.gutter
        height: row.height
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
          var ctx = getContext("2d")
          ctx.reset()
          var h = height, mid = h / 2, w = root.lane
          function x(column) { return Style.space(5) + Math.min(column, 5) * w + w / 2 }
          function tone(color) { return root.lanes[Math.abs(color) % root.lanes.length] }
          ctx.lineWidth = 1.5
          ctx.lineCap = "round"
          var segs = modelData.lanes
          var node = x(modelData.column)
          for (var i = 0; i < segs.length; i++) {
            var s = segs[i], a = x(s.from), b = x(s.to)
            ctx.strokeStyle = tone(s.color)
            ctx.setLineDash(s.dashed ? [3, 3] : [])
            ctx.beginPath()
            if (s.kind === 0) { ctx.moveTo(a, 0); ctx.lineTo(a, h) }
            else if (s.kind === 1) {
              ctx.moveTo(a, 0)
              if (a === b) ctx.lineTo(a, mid); else ctx.bezierCurveTo(a, mid, node, 0, node, mid)
            } else {
              ctx.moveTo(a, mid)
              if (a === b) ctx.lineTo(a, h); else ctx.bezierCurveTo(a, h, b, mid, b, h)
            }
            ctx.stroke()
          }
          ctx.setLineDash([])
          ctx.beginPath()
          ctx.arc(node, mid, modelData.merge ? 3.5 : 4, 0, Math.PI * 2)
          if (modelData.merge) { ctx.fillStyle = pal.ground; ctx.fill(); ctx.lineWidth = 2; ctx.strokeStyle = tone(modelData.color); ctx.stroke() }
          else { ctx.fillStyle = tone(modelData.color); ctx.fill() }
        }
      }
      Row {
        id: refs
        anchors.left: parent.left
        anchors.leftMargin: root.gutter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(4)
        Repeater {
          model: row.shown
          delegate: Chip {
            required property int index
            text: row.modelData.refs[index]
            tip: text
            tint: pal.accent
            limit: Math.floor(row.budget / row.shown) - Style.space(4)
          }
        }
        Chip { visible: row.extra > 0; text: "+" + row.extra; tip: row.modelData.refs.slice(row.shown).join("\n"); tint: pal.dim }
      }
      Text {
        anchors.left: refs.right
        anchors.leftMargin: modelData.refs.length ? Style.space(8) : 0
        anchors.right: authorText.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: modelData.subject
        elide: Text.ElideRight
        color: pal.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        Tip { objectName: "graph-subject"; text: row.tips.subject }
      }
      Text {
        id: authorText
        anchors.right: parent.right
        anchors.rightMargin: Style.space(10)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: modelData.author + (modelData.time > 0 ? " · " + Model.ago((root.now - modelData.time * 1000) / 1000) : "")
        color: pal.dim
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        Tip { objectName: "graph-meta"; text: row.tips.meta }
      }
    }
  }
}
