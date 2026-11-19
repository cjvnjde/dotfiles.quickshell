import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property bool enabled: false
    property bool available: false
    readonly property bool busy: probe.running || changeMode.running

    function toggle() {
        if (available && !busy) changeMode.running = true;
    }

    // Mako owns the state: preserve it across shell reloads and share one probe
    // across monitors. Toggle only our mode, leaving other mako modes intact.
    Process {
        id: changeMode
        command: ["makoctl", "mode", "-t", "do-not-disturb"]
        onExited: (exitCode) => {
            if (exitCode !== 0) console.warn("Could not toggle mako focus mode:", exitCode);
            probe.running = true;
        }
    }
    Process {
        id: probe
        property string modes: ""
        command: ["makoctl", "mode"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: probe.modes = text
        }
        onExited: (exitCode) => {
            root.available = exitCode === 0;
            if (root.available)
                root.enabled = probe.modes.trim().split(/\s+/).includes("do-not-disturb");
        }
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: { if (!root.busy) probe.running = true; }
    }
}
