import QtQuick
import qs.Commons
import "Model.js" as Model

// What git is stopped in, with what is needed to go on: the steps of a rebase as a bar, the commit it stopped at, the files in conflict,
// and Continue and Abort. The app does the work and asks before an abort; the card only asks.
Rectangle {
  id: root

  // From Model.operationView; null when nothing is stopped.
  property var view: null

  signal continueRequested()
  signal abortRequested()

  visible: !!view
  implicitHeight: visible ? column.implicitHeight + Style.space(20) : 0
  radius: Style.space(8)
  color: pal.wash
  border.width: 1
  border.color: pal.line

  Tones { id: pal }

  readonly property color accentTint: view && view.stuck ? pal.alert : pal.running

  Column {
    id: column
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.space(10)
    spacing: Style.space(6)

    Row {
      spacing: Style.space(6)
      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: "operation"
        size: Style.space(14)
        color: root.accentTint
      }
      Text {
        objectName: "operationTitle"
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.view ? root.view.title : ""
        color: root.accentTint
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }
    }

    // The steps: a segment each up to 40, one bar beyond that. Done is green, the step git stopped at is red while files are in
    // conflict and amber after, the rest is plain.
    Row {
      id: segments
      objectName: "operationSegments"
      width: parent.width
      spacing: Style.space(3)
      visible: !!root.view && root.view.segments.length > 0
      Repeater {
        model: root.view ? root.view.segments : []
        delegate: Rectangle {
          required property string modelData
          width: (segments.width - segments.spacing * (root.view.segments.length - 1)) / root.view.segments.length
          height: Style.space(4)
          radius: height / 2
          color: modelData === "done" ? pal.ok : modelData === "now" ? pal.running : modelData === "stuck" ? pal.alert : pal.line
        }
      }
    }
    Rectangle {
      objectName: "operationBar"
      width: parent.width
      height: Style.space(4)
      radius: height / 2
      color: pal.line
      visible: !!root.view && root.view.total > 1 && root.view.segments.length === 0
      Rectangle {
        width: parent.width * (root.view ? root.view.fraction : 0)
        height: parent.height
        radius: height / 2
        color: pal.ok
      }
    }

    Row {
      visible: !!root.view && root.view.stoppedHash !== ""
      spacing: Style.space(6)
      width: parent.width
      Text {
        id: stoppedAt
        textFormat: Text.PlainText
        text: Model.tr("Stopped at")
        color: pal.dim
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      Text {
        id: stoppedHash
        objectName: "operationHash"
        textFormat: Text.PlainText
        text: root.view ? root.view.stoppedHash : ""
        color: pal.text
        font.family: "monospace"
        font.pixelSize: Style.font.bodySmall
      }
      Text {
        width: parent.width - stoppedAt.implicitWidth - stoppedHash.implicitWidth - parent.spacing * 2
        textFormat: Text.PlainText
        text: root.view ? root.view.stoppedSubject : ""
        elide: Text.ElideRight
        color: pal.dim
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }

    Text {
      objectName: "operationDetail"
      width: parent.width
      textFormat: Text.PlainText
      text: root.view ? root.view.detail : ""
      wrapMode: Text.WordWrap
      color: pal.dim
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    Repeater {
      model: root.view ? root.view.files : []
      delegate: Item {
        required property var modelData
        width: column.width
        height: Style.space(20)
        Rectangle {
          id: badge
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(16)
          height: Style.space(16)
          radius: Style.space(4)
          color: Qt.rgba(pal.alert.r, pal.alert.g, pal.alert.b, 0.16)
          Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: "U"
            color: pal.alert
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }
        Text {
          id: fileName
          anchors.left: badge.right
          anchors.leftMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.name
          color: pal.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }
        Text {
          anchors.left: fileName.right
          anchors.leftMargin: Style.space(8)
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.dir
          elide: Text.ElideMiddle
          color: pal.faint
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
        Tip { text: modelData.path }
      }
    }
    Text {
      visible: !!root.view && root.view.more > 0
      textFormat: Text.PlainText
      text: root.view ? Model.tr("and {count} more", { count: root.view.more }) : ""
      color: pal.faint
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    Item {
      width: parent.width
      height: Style.space(26)
      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(8)
        Chip {
          objectName: "operationContinue"
          strong: true
          tint: pal.ok
          text: Model.tr("Continue")
          enabled: !!root.view && root.view.canContinue
          opacity: enabled ? 1 : 0.45
          tip: enabled ? Model.tr("Continue the {kind}", { kind: root.view ? root.view.kind : "" }) : Model.tr("Resolve the files in conflict first")
          onClicked: root.continueRequested()
        }
        Chip {
          objectName: "operationAbort"
          strong: true
          tint: pal.alert
          text: Model.tr("Abort {kind}", { kind: root.view ? root.view.kind : "" })
          tip: Model.tr("Abort the {kind}. Git Atlas asks first.", { kind: root.view ? root.view.kind : "" })
          onClicked: root.abortRequested()
        }
      }
    }
  }
}
