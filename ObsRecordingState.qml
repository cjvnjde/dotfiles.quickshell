pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") ?? ""
    property string status: ""
    property real seconds: 0
    readonly property bool active: status !== ""
    readonly property bool paused: status === "paused"
    readonly property string timecode: [Math.floor(seconds / 3600),
        Math.floor(seconds / 60) % 60, seconds % 60]
        .map(value => String(value).padStart(2, "0")).join(":")

    FileView {
        id: heartbeat
        path: root.runtimeDir ? root.runtimeDir + "/quickshell-obs-recording" : ""
        printErrors: false
        onLoaded: {
            const fields = /^(recording|paused) (\d+) (\d+)$/.exec(text().trim());
            if (!fields || Math.abs(Date.now() / 1000 - Number(fields[3])) >= 3) {
                root.status = "";
                return;
            }
            root.seconds = Number(fields[2]);
            root.status = fields[1];
        }
        onLoadFailed: root.status = ""
    }

    // Poll the tiny runtime file asynchronously, including when OBS has not created it yet.
    Timer {
        interval: 500
        repeat: true
        running: root.runtimeDir !== ""
        onTriggered: heartbeat.reload()
    }
}
