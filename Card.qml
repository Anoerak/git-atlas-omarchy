import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// The card: the repository and its state at the top, what is going on, four tabs, and the keys at the foot. Every change it asks
// for goes to Git Atlas as a `gapplication action`, so the app stays the one that does the work and checks what it is asked.
PanelKeyCatcher {
  id: root

  property var feed: null
  property bool live: false
  property string tab: "Changes"
  property string repoPath: ""
  property bool menuOpen: false
  // The menu of a row: the entries it was opened with and where the row is, in the card's own coordinates.
  property bool rowMenuOpen: false
  property var rowMenuEntries: []
  property real rowMenuTop: 0
  property real rowMenuBottom: 0
  property double now: Date.now()
  property bool returned: false

  readonly property var repo: Model.pickRepo(feed, repoPath)
  readonly property var operation: Model.operationView(feed, repo)
  // The pills of what is going on, without the stopped operation of the repository shown: the block below says all of it.
  readonly property var lead: Model.leadView(pills)
  readonly property var pills: feed ? feed.activities.filter(function (item) { return !(item.kind === "operation" && operation && item.repoPath === repo.path) }) : []
  readonly property bool away: !live || !feed
  readonly property var tabs: Model.TABS.map(function (name) { return { name: name, label: Model.tabLabel(name), badge: Model.badge(feed, name, repo) } })
  // The lists, for tests that drive the card without a keyboard.
  readonly property alias changesView: changes
  readonly property alias operationBlock: opBlock
  readonly property alias activityBlock: leadBlock
  readonly property alias rowMenu: rowMenu
  readonly property var list: tab === "Graph" ? graph : tab === "Changes" ? changes : tab === "Pulls" ? pulls : inbox

  signal run(var argv)
  signal dismissed()

  blocked: changes.typing
  implicitWidth: Style.space(600)
  // The lists keep their room when a block shows above the tabs: the card grows by the height of the blocks, up to a limit.
  implicitHeight: Math.min(Style.space(780), Style.space(500) + opBlock.implicitHeight + leadBlock.implicitHeight + (opBlock.visible ? Style.space(8) : 0) + (leadBlock.visible ? Style.space(8) : 0))

  function cycleTab(step) {
    var at = Model.TABS.indexOf(tab)
    tab = Model.TABS[(at + step + Model.TABS.length) % Model.TABS.length]
  }
  function nextRepo() {
    if (!feed || feed.repos.length < 2) return
    var at = 0
    for (var i = 0; i < feed.repos.length; i++) if (repo && feed.repos[i].path === repo.path) at = i
    repoPath = feed.repos[(at + 1) % feed.repos.length].path
  }
  // Something shown in the app: the card has done its part and gets out of the way.
  function show(argv) {
    if (!argv) return
    root.run(argv)
    root.dismissed()
  }
  function openRowMenu(entries, top, bottom) {
    if (away || !entries || !entries.length) return
    menuOpen = false
    rowMenuEntries = entries
    rowMenuTop = top
    rowMenuBottom = bottom
    rowMenuOpen = true
  }
  function closeRowMenu() { rowMenuOpen = false }
  // The menu of the row under the cursor of the tab on show.
  function openMenuOfCursor() {
    if (away) return
    if (rowMenuOpen) { closeRowMenu(); return }
    list.openMenu()
  }
  // What an entry does: something shown in the app gets the card out of the way, the rest runs and the card stays.
  function pickedFromRow(entry) {
    closeRowMenu()
    if (!entry || !entry.argv) return
    if (entry.show) root.show(entry.argv)
    else root.run(entry.argv)
  }
  function pickedFromMenu(name) {
    menuOpen = false
    if (name === "quit") root.run(Model.plainArgs("quit"))
    else if (name === "settings") show(Model.plainArgs("open-settings"))
    else if (name === "repository") show(Model.plainArgs("open-repository"))
    else show(Model.startArgs())
  }

  Tones { id: pal }

  onVisibleChanged: if (!visible) { rowMenuOpen = false; menuOpen = false }
  // The Menu key: the specific key signal comes before the catcher's own `pressed`, so this does not touch its keys.
  Keys.onMenuPressed: function(event) {
    if (blocked || away) { event.accepted = false; return }
    openMenuOfCursor()
  }

  Timer {
    interval: 30000
    repeat: true
    running: root.visible && !root.away
    onTriggered: root.now = Date.now()
  }

  onMoveRequested: function(dx, dy) {
    if (rowMenuOpen) { if (dy !== 0) rowMenu.move(dy); return }
    if (menuOpen) return
    if (dx !== 0) cycleTab(dx)
    else if (list.count > 0) list.cursor = Math.max(0, Math.min(list.count - 1, list.cursor + dy))
  }
  onTabRequested: function(direction) { if (!rowMenuOpen) cycleTab(direction) }
  onCloseRequested: { if (rowMenuOpen) closeRowMenu(); else if (menuOpen) menuOpen = false; else dismissed() }
  onReturnRequested: returned = true
  onActivateRequested: function(modifiers) {
    var enter = returned
    returned = false
    if (rowMenuOpen) { rowMenu.pick(); return }
    if (away || menuOpen) return
    if (tab === "Changes" && !enter) changes.toggle()
    else list.open()
  }
  onTextKey: function(text, modifiers) {
    if (modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier) || away) return
    if (rowMenuOpen) { if (text === ".") closeRowMenu(); return }
    if (text === ".") openMenuOfCursor()
    else if (text >= "1" && text <= "4") tab = Model.TABS[Number(text) - 1]
    else if (text === "c") { tab = "Changes"; Qt.callLater(changes.focusMessage) }
    else if (text === "s" && tab === "Changes") changes.toggle()
    else if (text === "a" && tab === "Changes") changes.stageAll(true)
    else if (text === "A" && tab === "Changes") changes.stageAll(false)
    else if (text === "d" && tab === "Inbox") inbox.done(false)
    else if (text === "m" && tab === "Inbox") inbox.done(true)
    else if (text === "r") nextRepo()
    else if (text === "o") list.open()
  }

  Column {
    id: top
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    spacing: Style.space(8)

    Item {
      width: parent.width
      height: Style.space(26)

      Chip {
        id: menuChip
        objectName: "menuChip"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        icon: "more"
        tip: root.menuOpen ? "" : Model.tr("Options")
        strong: root.menuOpen
        tint: pal.dim
        onClicked: root.menuOpen = !root.menuOpen
      }

      // Everything left of the menu button, in a box of its own that clips: the name of the repository and the branch can be long, and
      // nothing in here can paint over the button or past the card. The chip keeps to the room the hint leaves, the hint gives way
      // before the chip does, and a cut name rolls while the pointer is over it.
      Item {
        id: lead
        anchors.left: parent.left
        anchors.right: menuChip.left
        anchors.rightMargin: Style.space(8)
        height: parent.height
        clip: true

        Chip {
          id: repoChip
          objectName: "repoChip"
          anchors.verticalCenter: parent.verticalCenter
          icon: "app"
          rolls: true
          tip: root.feed && root.feed.repos.length > 1 ? Model.tr("Show the next repository (r)") : ""
          limit: Math.max(Style.space(80), lead.width - (hint.visible ? hint.implicitWidth + Style.space(8) : 0))
          tint: root.away ? pal.muted : pal.accent
          text: root.away ? "Git Atlas" : (root.repo ? root.repo.name + (root.repo.branch ? " · " + root.repo.branch : "") : "Git Atlas")
          onClicked: root.nextRepo()
        }
        Text {
          id: hint
          objectName: "hint"
          anchors.left: repoChip.right
          anchors.leftMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          // Only when the chip, whole, and the hint both fit.
          visible: !root.away && !!root.feed && root.feed.repos.length > 1 && fits
          readonly property bool fits: wholeChip.implicitWidth + Style.space(8) + implicitWidth <= lead.width
          textFormat: Text.PlainText
          text: root.feed ? Model.tr("{count} repositories · r switches", { count: root.feed.repos.length }) : ""
          color: pal.faint
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
        // The chip as wide as its whole text, to tell whether the hint has room. Never shown.
        Chip {
          id: wholeChip
          visible: false
          icon: repoChip.icon
          text: repoChip.text
        }
      }
    }

    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: root.away ? Model.tr("Git Atlas is not running") : Model.statusLine(root.tab, root.feed, root.repo, root.now)
      elide: Text.ElideRight
      color: pal.dim
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    Flow {
      id: activityFlow
      width: parent.width
      spacing: Style.space(6)
      visible: !root.away && root.pills.length > 0
      Repeater {
        model: root.pills
        // A pull request's title can be as long as it likes: the pill keeps to the card and rolls while the pointer is on it.
        delegate: Chip {
          required property var modelData
          limit: activityFlow.width
          rolls: true
          strong: true
          icon: modelData.icon
          count: modelData.count
          tint: pal.tint(modelData.tint)
          text: modelData.title + (modelData.subtitle ? " · " + modelData.subtitle : "")
          // What the icon, the count and the text are; the text is also cut, and rolls, so the whole of it is here.
          readonly property var tips: Model.activityTips(modelData)
          iconTip: tips.icon
          countTip: tips.count
          textTip: tips.text
          onClicked: root.show(Model.activityArgs(modelData))
        }
      }
    }

    OperationBlock {
      id: opBlock
      objectName: "operationBlock"
      width: parent.width
      view: root.away ? null : root.operation
      onContinueRequested: root.run(Model.continueArgs(root.operation.repoPath))
      onAbortRequested: root.show(Model.abortArgs(root.operation.repoPath))
    }

    ActivityBlock {
      id: leadBlock
      objectName: "activityBlock"
      width: parent.width
      view: root.away ? null : root.lead
      onOpened: function(argv) { root.show(argv) }
    }

    TabBar {
      // Four tabs need about 270 pixels; a card narrower than that cuts the last one instead of painting outside itself.
      width: parent.width
      clip: true
      visible: !root.away
      tabs: root.tabs
      current: root.tab
      onPicked: function(name) { root.tab = name }
    }
  }

  Item {
    id: body
    anchors.top: top.bottom
    anchors.topMargin: Style.space(8)
    anchors.bottom: hints.top
    anchors.bottomMargin: Style.space(4)
    anchors.left: parent.left
    anchors.right: parent.right
    clip: true

    Column {
      visible: root.away
      anchors.centerIn: parent
      spacing: Style.space(10)
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        text: Model.tr("Start Git Atlas to see its repositories here")
        color: pal.dim
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Chip {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Model.tr("Start Git Atlas")
        strong: true
        tint: pal.accent
        onClicked: root.run(Model.startArgs())
      }
    }

    GraphList {
      id: graph
      visible: !root.away && root.tab === "Graph"
      anchors.fill: parent
      repo: root.repo
      now: root.now
      onRun: function(argv) { root.run(argv) }
      onShow: function(argv) { root.show(argv) }
      onMenuRequested: function(entries, top, bottom) { root.openRowMenu(entries, body.y + top, body.y + bottom) }
    }
    ChangesList {
      id: changes
      visible: !root.away && root.tab === "Changes"
      anchors.fill: parent
      repo: root.repo
      onRun: function(argv) { root.run(argv) }
      onShow: function(argv) { root.show(argv) }
      onMenuRequested: function(entries, top, bottom) { root.openRowMenu(entries, body.y + top, body.y + bottom) }
      onLeave: root.forceActiveFocus()
    }
    PullsList {
      id: pulls
      visible: !root.away && root.tab === "Pulls"
      anchors.fill: parent
      feed: root.feed
      onRun: function(argv) { root.run(argv) }
      onShow: function(argv) { root.show(argv) }
      onMenuRequested: function(entries, top, bottom) { root.openRowMenu(entries, body.y + top, body.y + bottom) }
    }
    InboxList {
      id: inbox
      visible: !root.away && root.tab === "Inbox"
      anchors.fill: parent
      feed: root.feed
      onRun: function(argv) { root.run(argv) }
      onShow: function(argv) { root.show(argv) }
      onMenuRequested: function(entries, top, bottom) { root.openRowMenu(entries, body.y + top, body.y + bottom) }
    }
  }

  Hints {
    id: hints
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    tab: root.tab
    away: root.away
    menu: root.rowMenuOpen
  }

  // A press anywhere but on the menu closes it, and goes no further: the press is taken here and the menu closes on its release, so
  // that what is under the pointer never sees the click.
  MouseArea {
    visible: root.rowMenuOpen
    anchors.fill: parent
    z: 9
    acceptedButtons: Qt.AllButtons
    onReleased: root.closeRowMenu()
  }
  RowMenu {
    id: rowMenu
    objectName: "rowMenu"
    visible: root.rowMenuOpen
    z: 10
    entries: root.rowMenuEntries
    x: Math.max(Style.space(8), Math.min(root.width - width - Style.space(8), Style.space(56)))
    // Under the row, or over it when the foot of the card would cut the menu.
    y: {
      var below = root.rowMenuBottom + Style.space(2)
      if (below + height <= hints.y - Style.space(2)) return below
      return Math.max(Style.space(4), root.rowMenuTop - height - Style.space(2))
    }
    onPicked: function(entry) { root.pickedFromRow(entry) }
  }

  OptionsMenu {
    visible: root.menuOpen
    z: 10
    anchors.top: parent.top
    anchors.topMargin: Style.space(30)
    anchors.right: parent.right
    onPicked: function(name) { root.pickedFromMenu(name) }
  }
}
