pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

// One watcher per session. Only follow the screen backlight, never keyboard LEDs.
Item {
    id: light
    signal changed(int percent)
    // The existing telemetry worker discovers the device. Brightness changes
    // still arrive immediately via FileView, independently of the sample rate.
    property string device: Sys.telemetry.backlightDevice
    property int maximum: 0
    property int current: -1
    property int last: -1
    onDeviceChanged: {
        maximum = 0
        current = last = -1
    }
    function update() {
        if (maximum <= 0 || current < 0) return
        const pct = Math.min(100,Math.round(100*current/maximum))
        if (last >= 0 && last !== pct) changed(pct)
        last = pct
    }
    FileView {
        path: light.device ? light.device + "/max_brightness" : ""
        printErrors: false
        onLoaded: {
            light.maximum = parseInt(text(),10) || 0
            light.update()
        }
    }
    FileView {
        path: light.device ? light.device + "/brightness" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const value = parseInt(text(),10)
            if (Number.isFinite(value)) light.current = value
            light.update()
        }
    }
}
