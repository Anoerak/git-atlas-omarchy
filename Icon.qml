import QtQuick
import QtQuick.Shapes
import "Icons.js" as Icons

// One of the icons of Icons.js, stroked in a colour and drawn at a size.
Item {
  id: root

  property string name: "app"
  property color color: "white"
  property real size: 16

  width: size
  height: size

  Shape {
    width: 24
    height: 24
    scale: root.size / 24
    transformOrigin: Item.TopLeft
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: root.color
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: Icons.path(root.name) }
    }
  }
}
