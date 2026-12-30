import QtQuick
import QtQuick.Layouts
import qs.sdk

PluginCard {
    id: root

    property var plugin: null
    signal closeRequested()

    readonly property var main: plugin.main
    readonly property var next: main.next
    readonly property var current: main.current
    readonly property bool ready: main.times.length > 0

    // Today's five; after Isha the Fajr row shows tomorrow's
    readonly property var rows: main.times.filter(p => p.day === 0).map(p =>
        next && next.day === 1 && p.id === next.id ? next : p)

    baseColor: plugin.theme.base
    implicitHeight: content.implicitHeight + plugin.s(28)

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: root.plugin.s(14)
        }
        spacing: root.plugin.s(8)

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                PluginText {
                    Layout.fillWidth: true
                    text: root.plugin.t("name", "Prayer Times")
                    font.pixelSize: root.plugin.s(14)
                    font.bold: true
                }

                PluginText {
                    Layout.fillWidth: true
                    text: (root.main.city ? root.main.city + " · " : "") + new Date(root.main.now).toLocaleDateString(Qt.locale(root.plugin.t("locale", "en_US")), "d MMMM yyyy")
                    textFormat: Text.PlainText
                    color: root.plugin.theme.subtext0
                    font.pixelSize: root.plugin.s(11)
                    elide: Text.ElideRight
                }
            }

            PluginIconButton {
                icon: "󰅖"
                onClicked: root.closeRequested()
            }
        }

        PluginText {
            Layout.fillWidth: true
            visible: !root.ready
            text: root.main.hasLocation
                ? root.plugin.t("no_times", "Prayer times cannot be calculated for this location today.")
                : root.plugin.t("no_location", "Allow the location permission and set your location in Settings, General.")
            wrapMode: Text.WordWrap
            font.pixelSize: root.plugin.s(12)
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.ready && root.next !== null
            spacing: root.plugin.s(4)

            RowLayout {
                Layout.fillWidth: true

                // The next prayer, not the last one: Fajr is over at sunrise, long before Dhuhr
                PluginText {
                    Layout.fillWidth: true
                    text: root.next ? root.main.name(root.next.id) : ""
                    font.pixelSize: root.plugin.s(18)
                    font.bold: true
                }

                PluginText {
                    text: root.next ? root.plugin.t("in", "in {time}").replace("{time}", root.main.timeLeft(root.next.at)) : ""
                    color: root.plugin.theme.teal
                    font.pixelSize: root.plugin.s(12)
                }
            }

            // Time passed between the last prayer and the next
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: root.plugin.s(5)
                radius: height / 2
                color: root.plugin.theme.surface1

                Rectangle {
                    width: root.current && root.next
                        ? parent.width * Math.max(0, Math.min(1, (root.main.now - root.current.at) / (root.next.at - root.current.at)))
                        : 0
                    height: parent.height
                    radius: parent.radius
                    color: root.plugin.theme.teal
                }
            }
        }

        Repeater {
            model: root.rows

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool isNext: root.next !== null && modelData.at === root.next.at
                readonly property color ink: isNext ? root.plugin.theme.base : root.plugin.theme.text

                Layout.fillWidth: true
                implicitHeight: root.plugin.s(30)
                radius: root.plugin.theme.borderRadius / 2
                color: isNext ? root.plugin.theme.teal : root.plugin.theme.surface0
                opacity: !isNext && modelData.at <= root.main.now ? 0.55 : 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: root.plugin.s(10)
                    anchors.rightMargin: root.plugin.s(10)

                    PluginText {
                        Layout.fillWidth: true
                        text: root.main.name(row.modelData.id)
                            + (row.modelData.day === 1 ? " · " + root.plugin.t("tomorrow", "Tomorrow") : "")
                        color: row.ink
                        font.pixelSize: root.plugin.s(12)
                        font.bold: row.isNext
                    }

                    PluginText {
                        text: root.main.clock(row.modelData.at)
                        color: row.ink
                        font.pixelSize: root.plugin.s(12)
                        font.bold: true
                    }
                }
            }
        }

        PluginText {
            Layout.fillWidth: true
            visible: root.ready
            text: root.plugin.t("method_" + root.main.method, root.main.method) + " · " + root.plugin.t(root.main.madhab, root.main.madhab)
            color: root.plugin.theme.subtext0
            font.pixelSize: root.plugin.s(10)
            elide: Text.ElideRight
        }
    }
}
