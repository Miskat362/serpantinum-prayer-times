import QtQuick
import QtQuick.Shapes
import qs.sdk

// A half ellipse showing how far the running period has gone. Static: it redraws only when
// `progress` changes, which is once a minute.
Item {
    id: root

    property real progress: 0
    property color accent: "white"
    property string startText: ""
    property string endText: ""
    property color labelColor: "white"
    property real stroke: 5
    property real labelSize: 11

    readonly property real inset: stroke + 2
    readonly property real rx: width / 2 - inset
    readonly property real ry: height - labelSize * 2 - inset
    readonly property real baseY: height - labelSize * 2
    readonly property real angle: Math.PI * (1 - Math.max(0, Math.min(1, progress)))
    readonly property real dotX: width / 2 + rx * Math.cos(angle)
    readonly property real dotY: baseY - ry * Math.sin(angle)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: Qt.alpha(root.accent, 0.25)
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            startX: root.inset
            startY: root.baseY
            PathArc {
                x: root.width - root.inset
                y: root.baseY
                radiusX: root.rx
                radiusY: root.ry
            }
        }

        ShapePath {
            strokeColor: root.progress > 0 ? root.accent : "transparent"
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            startX: root.inset
            startY: root.baseY
            PathArc {
                x: root.dotX
                y: root.dotY
                radiusX: root.rx
                radiusY: root.ry
            }
        }
    }

    Rectangle {
        width: root.stroke * 2.8
        height: width
        radius: width / 2
        x: root.dotX - width / 2
        y: root.dotY - height / 2
        color: root.accent
    }

    PluginText {
        x: Math.max(0, root.inset - width / 2)
        anchors.bottom: parent.bottom
        text: root.startText
        color: root.labelColor
        font.pixelSize: root.labelSize
        font.bold: true
    }

    PluginText {
        x: Math.min(root.width - width, root.width - root.inset - width / 2)
        anchors.bottom: parent.bottom
        text: root.endText
        color: root.labelColor
        font.pixelSize: root.labelSize
        font.bold: true
    }
}
