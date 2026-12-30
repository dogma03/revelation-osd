pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: osd
    property bool brightness: false
    property bool muted: false
    property int percent: 0
    property int previous: -1
    property bool previouslyMuted: false
    readonly property bool watchVolume: !WidgetPrefs.sessionLocked && WidgetPrefs.ascii("asciiVolume")
    readonly property bool watchLight: Sys.telemetry.watchBacklight
    ActiveOutput { id: output; requested: lifetime.running }
    screen: output.target
    visible: lifetime.running && output.ready && (brightness ? watchLight : watchVolume)
    anchors.bottom: true
    margins.bottom: 76
    implicitWidth: Math.min(330, (screen?.width ?? 400)-24)
    implicitHeight: 76
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kiroshi-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function showLevel(isLight, level, silent) {
        brightness = isLight
        percent = level
        muted = silent
        lifetime.restart()
    }
    function volumeSample() {
        const level = Sys.volume.pct, silent = Sys.volume.muted
        if (watchVolume && previous >= 0 && level >= 0 && (previous !== level || previouslyMuted !== silent))
            showLevel(false,level,silent)
        previous = level
        previouslyMuted = silent
    }
    Component.onCompleted: volumeSample()
    Connections {
        target: Sys.volume
        function onPctChanged() { Qt.callLater(osd.volumeSample) }
        function onMutedChanged() { Qt.callLater(osd.volumeSample) }
    }
    Loader {
        active: osd.watchLight
        sourceComponent: AsciiBacklight {
            onChanged: pct => osd.showLevel(true,pct,false)
        }
    }
    Timer { id: lifetime; interval: WidgetPrefs.numberOption("osdDuration", 200, 10000, 1300) }
    AsciiGauge {
        anchors.fill: parent
        percent: osd.percent
        brightness: osd.brightness
        muted: osd.muted
    }
}
