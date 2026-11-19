pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: group
    default property alias islands: contents.data
    required property color base
    required property color surface
    required property color foreground
    required property color lavender
    // Place a left-expanding group in a right-anchored layout, and vice versa.
    property int direction: Qt.LeftEdge
    property bool pinned: false
    property bool holdOpen: false
    property int spacing: 4
    // Explicit island instances to retain when collapsed; never clone/reparent them.
    property var persistentIslands: []
    readonly property bool expanded: holdOpen || pinned || (hover.hovered && !dismissed && hoverRevealed)
    property bool dismissed: false
    property bool hoverRevealed: false
    property real progress: expanded ? 1 : 0
    Behavior on progress {
        NumberAnimation { duration: 200; easing.type: Easing.InOutCubic }
    }

    // State changes cannot affect expanded geometry: at progress=1 every island
    // uses its original slot. Packing active islands happens only on collapse.
    readonly property var layout: {
        let full = 0, compact = 0;
        const entries = [];
        for (const item of contents.children) {
            const keep = persistentIslands.includes(item);
            entries.push({ item: item, fullX: full, compactX: compact, keep: keep });
            if (!item.visible || item.width <= 0) continue;
            full += item.width + spacing;
            if (keep) compact += item.width + spacing;
        }
        return { entries: entries, fullWidth: full, compactWidth: compact };
    }

    implicitWidth: toggle.width + reveal.width
    implicitHeight: 20
    width: implicitWidth
    height: implicitHeight

    function togglePinned(): void {
        pinned = !pinned;
        // Unpinning must close immediately, even with the pointer on the toggle.
        dismissed = !pinned;
    }

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (!hovered) {
                group.dismissed = false;
                group.hoverRevealed = false;
            }
        }
    }

    Item {
        id: reveal
        x: group.direction === Qt.LeftEdge ? 0 : toggle.width
        width: group.layout.compactWidth
            + (group.layout.fullWidth - group.layout.compactWidth) * group.progress
        height: group.height
        clip: true

        Item {
            id: contents
            x: group.direction === Qt.LeftEdge ? 0 : group.spacing
            width: reveal.width
            height: group.height
        }
    }

    Repeater {
        model: group.layout.entries
        delegate: Item {
            id: placement
            required property var modelData
            readonly property real collapsedX: modelData.keep ? modelData.compactX
                : modelData.fullX - (group.direction === Qt.LeftEdge
                    ? group.layout.fullWidth - group.layout.compactWidth : 0)
            Binding {
                target: placement.modelData.item
                property: "x"
                restoreMode: Binding.RestoreNone
                value: placement.collapsedX
                    + (placement.modelData.fullX - placement.collapsedX) * group.progress
            }
            Binding {
                target: placement.modelData.item
                property: "y"
                restoreMode: Binding.RestoreNone
                value: (group.height - placement.modelData.item.height) / 2
            }
            Binding {
                target: placement.modelData.item
                property: "opacity"
                restoreMode: Binding.RestoreNone
                value: placement.modelData.keep ? 1 : group.progress
            }
            Binding {
                target: placement.modelData.item
                property: "enabled"
                restoreMode: Binding.RestoreNone
                value: group.expanded || placement.modelData.keep
            }
            Binding {
                target: placement.modelData.item
                property: "z"
                restoreMode: Binding.RestoreNone
                value: placement.modelData.keep ? 1 : 0
            }
        }
    }

    Rectangle {
        id: toggle
        x: group.direction === Qt.LeftEdge ? reveal.width : 0
        width: 20
        height: group.height
        radius: 6
        color: group.pinned ? group.lavender : toggleMouse.containsMouse ? group.surface : group.base
        Accessible.role: Accessible.Button
        Accessible.name: group.pinned ? "Collapse island group" : "Pin island group open"
        Accessible.checkable: true
        Accessible.checked: group.pinned
        Accessible.onPressAction: group.togglePinned()

        BarText {
            anchors.centerIn: parent
            text: (group.direction === Qt.LeftEdge) !== group.expanded ? "<" : ">"
            color: group.pinned ? group.base : group.foreground
        }

        HoverHandler {
            onHoveredChanged: {
                if (hovered && !group.dismissed) group.hoverRevealed = true;
            }
        }

        MouseArea {
            id: toggleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: group.togglePinned()
        }
    }
}
