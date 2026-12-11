pragma ComponentBehavior: Bound

import QtQuick

Rectangle {
    id: island
    required property ObsRecordingState recording
    required property color base
    required property color foreground
    required property string fontFamily

    visible: recording.active
    width: Math.max(height, content.width + height - content.height)
    height: 20
    radius: 6
    color: base
    readonly property string description: recording.paused ? "OBS recording paused" : "OBS recording"
    Accessible.role: Accessible.StaticText
    Accessible.name: description + " · " + recording.timecode

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 2

        Item {
            width: 12
            height: 12
            anchors.verticalCenter: content.verticalCenter

            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: width
                radius: width / 2
                color: "#f38ba8"
                visible: !island.recording.paused
            }

            BarIcon {
                anchors.centerIn: parent
                text: "\uf28b"
                color: "#f9e2af"
                fontFamily: island.fontFamily
                visible: island.recording.paused
            }
        }

        BarText {
            anchors.verticalCenter: content.verticalCenter
            text: island.recording.timecode
            color: island.foreground
            font.features: { "tnum": 1 }
        }
    }

    HoverHandler { id: hover }
    BarTooltip {
        target: island
        text: island.description
        shown: island.enabled && hover.hovered
    }
}
