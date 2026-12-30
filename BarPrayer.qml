import QtQuick
import Quickshell
import qs as Shell
import qs.sdk

BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var next: main ? main.next : null
    property bool pinned: false
    // Whether this module's hover is counted in the controller, so only that gets taken back
    property bool hoverCounted: false

    // While pinned the panel counts as one more hovered item, so the controller never hides it
    function pin() {
        if (pinned)
            return;
        pinned = true;
        hoverMenu.hoveredItems++;
    }

    function open() {
        const point = anchorPointFor(root);
        const position = barWindow.barPosition;
        hoverMenu.place(barWindow.screen, point.x, point.y, position === "right", position === "bottom", isVertical);
        hoverMenu.isVisible = true;
    }

    function close() {
        pinned = false;
        hoverCounted = false;
        hoverMenu.resetHover();
        hoverMenu.menuHovered = false;
        hoverMenu.isVisible = false;
    }

    onClicked: {
        if (isPreview)
            return;
        if (pinned) {
            close();
            return;
        }
        open();
        pin();
    }

    Grid {
        columns: root.isVertical ? 1 : 3
        spacing: root.s(root.isVertical ? 2 : 6)
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        PluginIcon {
            text: "󱠧"
            color: root.plugin.theme.teal
            font.pixelSize: root.s(root.isVertical ? 18 : 16)
        }

        PluginText {
            visible: root.next !== null
            text: root.next ? root.main.name(root.next.id) : ""
            font.pixelSize: root.s(root.isVertical ? 9 : 13)
            font.bold: true
        }

        PluginText {
            visible: root.next !== null
            text: root.next ? root.main.timeLeft(root.next.at) : ""
            color: root.plugin.theme.teal
            font.pixelSize: root.s(root.isVertical ? 8 : 12)
        }
    }

    Shell.HoverMenuController {
        id: hoverMenu
    }

    Item {
        parent: root
        anchors.fill: parent

        HoverHandler {
            enabled: !root.isPreview
            onHoveredChanged: {
                if (!hovered) {
                    if (root.hoverCounted) {
                        root.hoverCounted = false;
                        hoverMenu.itemExited();
                    }
                    return;
                }
                if (!root.plugin.setting("openOnHover", true))
                    return;
                root.hoverCounted = true;
                hoverMenu.hoveredItems++;
                root.open();
            }
        }
    }

    LazyLoader {
        active: hoverMenu.isVisible

        PopupWindow {
            readonly property int side: hoverMenu.isSideBar ? (hoverMenu.alignRight ? Edges.Left : Edges.Right) : (hoverMenu.alignBottom ? Edges.Top : Edges.Bottom)

            anchor.window: root.barWindow
            anchor.rect.x: hoverMenu.targetX
            anchor.rect.y: hoverMenu.targetY
            anchor.rect.width: 1
            anchor.rect.height: 1
            anchor.edges: side
            anchor.gravity: side
            implicitWidth: root.s(360)
            implicitHeight: panel.implicitHeight
            color: "transparent"
            visible: true

            PrayerPanel {
                id: panel
                anchors.fill: parent
                plugin: root.plugin
                onCloseRequested: root.close()

                HoverHandler {
                    onHoveredChanged: {
                        hoverMenu.menuHovered = hovered;
                        if (hovered)
                            hoverMenu.cancelHide();
                        else
                            hoverMenu.requestHide();
                    }
                }
            }
        }
    }
}
