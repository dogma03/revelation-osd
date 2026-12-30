pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// A small pass-through overlay. Starting or dismissing it never gates login.
PanelWindow {
    id: boot
    property var readings: null
    property int step: 0
    readonly property bool allowed: WidgetPrefs.ascii("asciiBoot")
    readonly property bool busy: Ui.launcherOpen || Ui.powerOpen || Ui.notifyOpen || Ui.calendarOpen
        || Ui.batteryOpen || Ui.audioOpen || Ui.sysOpen || Ui.wallpaperOpen || Ui.wifiOpen
        || Ui.btOpen || !!Ui.mediaScreen
    visible: readings !== null && allowed && !busy && output.ready
    onAllowedChanged: if (!allowed) readings = null
    onBusyChanged: if (busy) readings = null
    ActiveOutput { id: output; requested: boot.readings !== null }
    screen: output.target
    implicitWidth: Math.max(1,Math.min(readings?.scan ? 574 : 488, (screen?.width ?? 540)-32))
    implicitHeight: readings?.scan ? 308 : 252
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kiroshi-startup"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function show(preview) {
        if (!allowed || busy || query.running || (!preview && WidgetPrefs.savingPower)) return
        query.exec(["python3", "-I", Quickshell.shellPath("scripts/ascii-boot.py"),
                    "--" + (WidgetPrefs.systemScan ? "scan-" : "") + (preview ? "preview" : "session")])
    }
    IpcHandler {
        target: "kiroshiAscii"
        function previewBoot(): void { boot.show(true) }
    }
    Timer { interval: 200; running: true; onTriggered: boot.show(false) }
    Process {
        id: query
        stdout: StdioCollector {
            onStreamFinished: {
                if (!boot.allowed || boot.busy) return
                try {
                    const info = JSON.parse(text || "{}")
                    if (info.logo?.length) {
                        boot.step = 0
                        boot.readings = info
                    }
                } catch (err) { console.warn("Revelation: invalid startup readings", err) }
            }
        }
    }
    Timer {
        interval: Math.round(68/WidgetPrefs.asciiSpeed)
        running: boot.visible
        repeat: true
        onTriggered: if (++boot.step >= 36) boot.readings = null
    }
    Loader {
        anchors.fill: parent
        active: boot.visible
        sourceComponent: AsciiBootCard {
            info: boot.readings ?? ({})
            step: boot.step
            opacity: Math.min(1, (36-step)/5)
        }
    }
}
