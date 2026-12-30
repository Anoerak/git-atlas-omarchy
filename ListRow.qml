import QtQuick
import qs.Commons

// A row of a list: a wash under the pointer, a stronger one under the cursor, a thin line on the one the app would open.
Rectangle {
  id: root

  property bool selected: false
  property bool lit: false
  readonly property bool hovered: hover.hovered
  signal clicked()
  // A right press: the menu of the row.
  signal menuRequested()

  height: Style.space(30)
  radius: Style.space(5)
  color: selected ? pal.hover : (hovered ? pal.wash : "transparent")
  border.width: selected ? 1 : 0
  border.color: pal.line

  Tones { id: pal }
  HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: root.clicked() }
  TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.menuRequested() }
}
