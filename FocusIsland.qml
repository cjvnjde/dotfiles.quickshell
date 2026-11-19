pragma ComponentBehavior: Bound

import QtQuick

Rectangle {
    id: island
    required property var focusState
    required property color base
    required property color surface
    required property color foreground
    required property color lavender
    required property string fontFamily

    // Reserve one fixed slot for both glyphs so toggling never shifts siblings.
    width: height
    height: 20
    radius: 6
    color: island.focusState.enabled || toggleMouse.containsMouse ? surface : base
    Accessible.role: Accessible.Button
    Accessible.name: "Focus mode"
    Accessible.checkable: true
    Accessible.checked: island.focusState.enabled
    Accessible.onPressAction: island.focusState.toggle()

    BarIcon {
        id: toggleIcon
        anchors.centerIn: parent
        text: island.focusState.enabled ? "\uf1f6" : "\uf0f3"
        color: island.focusState.enabled ? island.lavender : island.foreground
        opacity: island.focusState.available ? 1 : 0.5
        fontFamily: island.fontFamily
    }
    BarTooltip {
        target: island
        text: !island.focusState.available ? "Focus mode unavailable · Cannot reach mako"
            : island.focusState.enabled
                ? "Focus mode on · Click to allow notification popups and sounds"
                : "Focus mode off · Click to silence notification popups and sounds"
        shown: toggleMouse.containsMouse
    }
    MouseArea {
        id: toggleMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: island.focusState.available && !island.focusState.busy
            ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: island.focusState.toggle()
    }
}
