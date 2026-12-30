pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: gauge
    required property bool brightness
    required property bool muted
    required property int percent
    readonly property color ink: WidgetPrefs.asciiColor || Theme.accent
    readonly property int count: Math.max(6, Math.floor((width-108)/9 * WidgetPrefs.asciiDensity))
    readonly property int filled: Math.round(count*Math.max(0,Math.min(100,muted ? 0 : percent))/100)
    implicitWidth: 330
    implicitHeight: 76
    color: Theme.surface
    AsciiFrame { heavy: true; ink: gauge.ink }
    component Caption: Text {
        font.family: WidgetPrefs.asciiFont
        textFormat: Text.PlainText
        font.pixelSize: 13
        color: Theme.fg
    }
    Caption {
        x: 18; y: 14
        text: gauge.brightness ? WidgetPrefs.label("☼  ЯРКОСТЬ","☼  BRIGHTNESS")
              : gauge.muted ? WidgetPrefs.label("×  ЗВУК ВЫКЛЮЧЕН","×  MUTED") : WidgetPrefs.label("♪  ГРОМКОСТЬ","♪  VOLUME")
        color: gauge.ink
        font.bold: true
        font.letterSpacing: 1.2
    }
    Caption {
        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 14
        text: gauge.percent + "%"
    }
    Caption {
        x: 18; y: 36; width: parent.width-36
        font.pixelSize: Math.min(20,Math.floor(width/(gauge.count+2)/0.61))
        horizontalAlignment: Text.AlignHCenter
        color: gauge.muted ? Theme.muted : gauge.ink
        text: {
            const ramp = WidgetPrefs.asciiSymbols
            const lit = ramp[ramp.length-1], idle = ramp[0]
            return "[" + lit.repeat(gauge.filled) + idle.repeat(gauge.count-gauge.filled) + "]"
        }
    }
}
