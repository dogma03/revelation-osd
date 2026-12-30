pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Rectangle {
    id: splash
    required property var info
    required property int step
    readonly property color ink: WidgetPrefs.asciiColor || Theme.accent
    readonly property string symbol: WidgetPrefs.asciiSymbols.slice(-1)
    readonly property string unit: WidgetPrefs.label(" ГиБ"," GiB")
    readonly property var details: info.scan ? [
        ["Linux", info.kernel || "—"],
        [WidgetPrefs.label("ЦП · ","CPU · ") + info.threads, info.processor || "—"],
        [WidgetPrefs.label("Доступно памяти","Available RAM"),
            (info.available ?? "—") + " / " + info.memory + unit],
        [WidgetPrefs.label("Свободно на диске","Free disk space"), (info.free ?? "—") + unit],
        [WidgetPrefs.label("Дисплеи · аудиокарты","Displays · sound cards"),
            Quickshell.screens.length + " · " + info.audio],
        [WidgetPrefs.label("Канал связи","Network link"),
            info.link ? WidgetPrefs.label("поднят","up") : WidgetPrefs.label("отключён","down")],
        [WidgetPrefs.label("Батарея","Battery"), Sys.telemetry.bat >= 0 ? Sys.telemetry.bat + "%" : "—"]
    ] : [
        ["Linux", info.kernel || "—"],
        [WidgetPrefs.label("Потоки ЦП · память", "CPU threads · memory"),
            (info.threads || "—") + " · " + (info.memory || "—") + WidgetPrefs.label(" ГиБ"," GiB")],
        [WidgetPrefs.label("Экраны · звук","Displays · audio"), Quickshell.screens.length
            + " · " + (Sys.volume.pct >= 0 ? Sys.volume.pct + "%" : "…")],
        [WidgetPrefs.label("Телеметрия · виджеты", "Telemetry · widgets"),
            (Sys.telemetry.haveBaseline ? WidgetPrefs.label("готово","ready") : "…")
            + " · " + WidgetPrefs.catalog.filter(item => WidgetPrefs.enabled(item[0])).length]
    ]
    color: Theme.surface
    AsciiFrame { heavy: true }
    component Mono: Text {
        font.family: WidgetPrefs.asciiFont
        font.pixelSize: 13
        textFormat: Text.PlainText
        color: Theme.fg
        elide: Text.ElideRight
    }
    Mono {
        y: 13
        anchors.horizontalCenter: parent.horizontalCenter
        color: splash.ink
        font.pixelSize: Math.min(14,Math.max(8,Math.floor((splash.width-42)/26)))
        lineHeight: 0.91
        text: (splash.info.logo || []).map((row, i) => {
            const end = Math.max(0, Math.min(row.length, (splash.step-i+1)*9))
            return row.slice(0,end).replace(/#/g, () => splash.symbol) + " ".repeat(row.length-end)
        }).join("\n")
    }
    Column {
        x: 26; y: 116
        width: parent.width - x*2
        Repeater {
            model: splash.details
            Item {
                id: row
                required property int index
                required property var modelData
                width: parent.width
                height: 22
                opacity: splash.step >= 8+index*(splash.info.scan ? 2 : 3) ? 1 : 0
                Mono { text: "> " + row.modelData[0]; width: parent.width*(splash.info.scan ? 0.36 : 0.51); color: splash.ink }
                Mono {
                    text: row.modelData[1]
                    anchors.right: parent.right
                    width: parent.width*(splash.info.scan ? 0.63 : 0.48)
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }
    Mono {
        anchors.horizontalCenter: parent.horizontalCenter
        y: splash.info.scan ? 273 : 213
        color: splash.ink
        text: {
            const count = Math.max(6,Math.floor((splash.width-76)/8))
            const active = Math.round(Math.min(1,splash.step/26)*count)
            return "[" + splash.symbol.repeat(active) + WidgetPrefs.asciiSymbols[0].repeat(count-active) + "]"
        }
    }
}
