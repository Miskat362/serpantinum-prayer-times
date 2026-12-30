import QtQuick
import QtQuick.Layouts
import qs.sdk
import "prayer.js" as Prayer

PluginCard {
    id: root

    property var plugin: null
    signal closeRequested()

    readonly property var main: plugin.main
    readonly property var next: main.next
    readonly property var current: Prayer.period(main.times, main.now)
    readonly property color accent: plugin.theme.teal
    readonly property var icons: ({ "fajr": "󰖜", "dhuhr": "󰖙", "asr": "󰖕", "maghrib": "󰖛", "isha": "󰖔" })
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
            spacing: root.plugin.s(10)

            Rectangle {
                implicitWidth: root.plugin.s(34)
                implicitHeight: root.plugin.s(34)
                radius: root.plugin.s(11)
                color: Qt.alpha(root.accent, 0.16)

                PluginIcon {
                    anchors.centerIn: parent
                    text: "󱠧"
                    color: root.accent
                    font.pixelSize: root.plugin.s(18)
                }
            }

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

        Item {
            Layout.fillWidth: true
            implicitHeight: root.plugin.s(132)
            visible: root.ready && root.current !== null && root.next !== null

            Arc {
                anchors.fill: parent
                anchors.leftMargin: root.plugin.s(10)
                anchors.rightMargin: root.plugin.s(10)
                progress: root.current && root.next ? (root.main.now - root.current.at) / (root.next.at - root.current.at) : 0
                accent: root.accent
                labelColor: root.plugin.theme.subtext0
                labelSize: root.plugin.s(10.5)
                stroke: root.plugin.s(5)
                startText: root.current ? root.main.clock(root.current.at) : ""
                endText: root.next ? root.main.clock(root.next.at) : ""
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.plugin.s(42)
                spacing: root.plugin.s(3)

                PluginText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.current ? root.main.name(root.current.id) : ""
                    font.pixelSize: root.plugin.s(17)
                    font.bold: true
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: root.plugin.s(5)

                    PluginText {
                        text: root.next ? "→ " + root.main.name(root.next.id) : ""
                        color: root.plugin.theme.subtext0
                        font.pixelSize: root.plugin.s(10.5)
                        font.bold: true
                    }

                    Pill {
                        visible: root.next !== null && root.next.day === 1
                        text: root.plugin.t("tomorrow", "Tomorrow")
                        size: root.plugin.s(8)
                    }
                }

                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.next ? root.plugin.t("in", "in {time}").replace("{time}", root.main.timeLeft(root.next.at)) : ""
                    size: root.plugin.s(9.5)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.ready
            spacing: root.plugin.s(6)

            Repeater {
                model: root.rows

                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool isNext: root.next !== null && modelData.at === root.next.at
                    readonly property color ink: isNext ? root.plugin.theme.base : root.plugin.theme.text

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: root.plugin.s(88)
                    radius: root.plugin.theme.borderRadius
                    color: isNext ? root.accent : root.plugin.theme.surface0
                    opacity: !isNext && modelData.at <= root.main.now ? 0.5 : 1

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - root.plugin.s(4)
                        spacing: root.plugin.s(3)

                        PluginText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: root.main.name(card.modelData.id)
                            color: card.ink
                            font.pixelSize: root.plugin.s(10)
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        PluginIcon {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: root.icons[card.modelData.id]
                            color: card.isNext ? card.ink : root.accent
                            font.pixelSize: root.plugin.s(17)
                        }

                        PluginText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: root.main.clock(card.modelData.at)
                            color: card.ink
                            font.pixelSize: root.plugin.s(9.5)
                            font.bold: true
                        }

                        Pill {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: card.modelData.day === 1
                            text: root.plugin.t("tomorrow", "Tomorrow")
                            size: root.plugin.s(7)
                            ink: card.ink
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            visible: root.ready
            color: Qt.alpha(root.plugin.theme.surface1, 0.4)
        }

        Column {
            Layout.fillWidth: true
            visible: root.ready
            spacing: root.plugin.s(2)

            PluginText {
                width: parent.width
                text: root.plugin.t("method_" + root.main.method, root.main.method) + " · " + root.plugin.t(root.main.madhab, root.main.madhab)
                color: root.plugin.theme.subtext1
                font.pixelSize: root.plugin.s(10)
                elide: Text.ElideRight
            }

            PluginText {
                width: parent.width
                visible: root.plugin.setting("reminders", true) && root.plugin.setting("offset", 10) > 0
                text: root.plugin.t("notify_hint", "Notifications {minutes} min before").replace("{minutes}", root.plugin.setting("offset", 10))
                color: root.plugin.theme.subtext0
                font.pixelSize: root.plugin.s(9.5)
                elide: Text.ElideRight
            }
        }
    }

    component Pill: Rectangle {
        property alias text: label.text
        property real size: 10
        property color ink: root.accent

        implicitWidth: label.implicitWidth + size * 1.4
        implicitHeight: size * 1.9
        radius: height / 2
        color: Qt.alpha(ink, 0.18)

        PluginText {
            id: label
            anchors.centerIn: parent
            color: parent.ink
            font.pixelSize: parent.size
            font.bold: true
        }
    }
}
