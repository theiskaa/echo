pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// How Echo looks: the colours, type and measures of its Mac app (Sources/EchoUI/DesignSystem), so its window here
// is the window there. Colours are the dark ones, with the light ones beside them.
Singleton {
  id: look

  property bool dark: true
  function either(inDark, inLight) { return dark ? inDark : inLight }
  function white(part) { return Qt.rgba(1, 1, 1, part) }
  function black(part) { return Qt.rgba(0, 0, 0, part) }
  function faded(colour, part) { return Qt.rgba(colour.r, colour.g, colour.b, part) }

  // Grounds.
  readonly property color ground: either("#18181a", "#f2f2f4")
  readonly property color card: either("#1f1f22", "#ffffff")
  readonly property color cardStroke: either(white(0.07), black(0.08))
  readonly property color group: either(white(0.05), "#ffffff")
  readonly property color groupStroke: either(white(0.06), black(0.065))
  readonly property color divider: either(white(0.1), black(0.1))
  readonly property color codeBox: either(white(0.06), black(0.04))
  readonly property color scrim: black(0.3)
  // What stands in for the Mac's glass: a card that floats, and a control on the title band.
  readonly property color floating: either("#272728", "#fefefe")
  readonly property color floatingStroke: either(white(0.14), black(0.1))
  readonly property color glass: either(white(0.1), white(0.85))
  readonly property color glassStroke: either(white(0.1), black(0.09))
  readonly property color shadow: either(black(0.5), black(0.16))
  // The settings have grounds of their own.
  readonly property color settingsSidebar: either("#111317", "#f3f4f6")
  readonly property color settingsPage: either("#0c0e11", "#ffffff")
  readonly property color settingsGroup: either("#15171b", "#f6f7f8")
  readonly property color settingsChosen: either("#24282e", "#e3e5e9")
  readonly property color settingsHere: either("#1a1d22", "#ffffff")
  readonly property color settingsSteps: either("#24272c", "#f3f4f6")

  // Controls.
  readonly property color fill: either(white(0.09), black(0.065))
  readonly property color fillPressed: either(white(0.13), black(0.1))
  readonly property color segment: either(white(0.17), "#ffffff")
  readonly property color controlStroke: either(white(0.08), black(0.11))
  readonly property color controlPressed: either(white(0.16), black(0.11))
  readonly property color glyphHover: either(white(0.08), black(0.05))
  readonly property color toggleStroke: either(white(0.12), black(0.1))
  readonly property color selection: either(white(0.12), "#ffffff")
  readonly property color selectionStroke: either(white(0.06), black(0.06))
  readonly property color rowHover: either(white(0.035), black(0.035))
  readonly property color switchOff: either("#464647", "#e5e5e5")

  // Ink.
  readonly property color label: either(white(0.85), black(0.85))
  readonly property color secondary: either(white(0.55), black(0.5))
  readonly property color tertiary: either(white(0.25), black(0.26))
  readonly property color glyph: either("#aeaeb2", "#5a5a5f")
  readonly property color device: "#8e8e93"
  readonly property color ink: "#161618"
  readonly property color overAccent: "#ffffff"

  // What a state says.
  readonly property color accent: "#007aff"
  readonly property color accentSoft: faded(accent, either(0.18, 0.1))
  readonly property color accentHeld: faded(accent, either(0.28, 0.18))
  readonly property color live: either("#30d158", "#34c759")
  readonly property color waiting: either("#ff9230", "#ff8d28")
  readonly property color waitingSoft: faded(waiting, either(0.18, 0.12))
  readonly property color destructive: either("#ff4245", "#ff383c")
  readonly property color badge: either("#6c6c70", "#8e8e93")

  // The status colour: what says that a device is using this computer, in the bar and in Echo's lists. The person
  // picks it in Echo's settings, and it is kept in a file, so the bar and the window, which are two programs, show
  // the same one.
  readonly property var statusKeys: ["system", "blue", "purple", "pink", "red", "orange", "yellow", "green", "graphite"]
  property string statusChoice: "system"
  // "system" is the accent of the Omarchy theme. The bar is given it by the shell; the window reads the theme.
  property var givenAccent: null
  property color readAccent: accent
  readonly property color themeAccent: givenAccent !== null ? givenAccent : readAccent
  function statusOf(key) {
    switch (key) {
    case "blue": return either("#0091ff", "#0088ff")
    case "purple": return either("#db34f2", "#cb30e0")
    case "pink": return either("#ff375f", "#ff2d55")
    case "red": return either("#ff4245", "#ff383c")
    case "orange": return either("#ff9230", "#ff8d28")
    case "yellow": return either("#ffd600", "#ffcc00")
    case "green": return either("#30d158", "#34c759")
    case "graphite": return either("#98989d", "#8e8e93")
    }
    return themeAccent
  }
  // What is drawn over a colour: white where that can be read, or else Echo's dark ink.
  function inkOn(colour) {
    function linear(part) { return part <= 0.04045 ? part / 12.92 : Math.pow((part + 0.055) / 1.055, 2.4) }
    var luminance = 0.2126 * linear(colour.r) + 0.7152 * linear(colour.g) + 0.0722 * linear(colour.b)
    return 1.05 / (luminance + 0.05) >= 3 ? "#ffffff" : "#161618"
  }
  readonly property color status: statusOf(statusChoice)
  readonly property color statusSoft: faded(status, either(0.18, 0.1))
  readonly property color statusInk: inkOn(status)

  readonly property string home: Quickshell.env("HOME") || ""
  // ECHO_SETTINGS names another file than the person's own, as a test does.
  readonly property string settingsFile: Quickshell.env("ECHO_SETTINGS")
    || ((Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/echo-linux/settings.json")
  readonly property string themeFolder: home + "/.local/state/omarchy/current"

  function chooseStatus(key) {
    if (statusKeys.indexOf(key) < 0 || key === statusChoice) return
    statusChoice = key
    // Written beside the file and moved over it, so nothing reads half of it.
    Quickshell.execDetached(["sh", "-c",
      'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1.new" && mv "$1.new" "$1"',
      "sh", settingsFile, JSON.stringify({ statusColor: key })])
  }
  function readSettings(words) {
    var kept = null
    try { kept = JSON.parse(words) } catch (e) { return }
    var key = kept && typeof kept.statusColor === "string" ? kept.statusColor : "system"
    statusChoice = statusKeys.indexOf(key) < 0 ? "system" : key
  }
  function readTheme(words) {
    var found = String(words || "").match(/^\s*accent\s*=\s*["']?(#[0-9A-Fa-f]{6})/m)
      || String(words || "").match(/^\s*color4\s*=\s*["']?(#[0-9A-Fa-f]{6})/m)
    if (found) readAccent = found[1]
  }

  // The file is read again where a change to it may have gone unseen, as when it wasn't there to be watched.
  function reread() { kept.reload() }

  FileView {
    id: kept
    path: look.settingsFile
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: look.readSettings(text())
  }
  FileView {
    id: themeColours
    path: look.themeFolder + "/theme/colors.toml"
    printErrors: false
    onLoaded: look.readTheme(text())
  }
  // A change of theme puts a new folder in the old one's place, and then writes the theme's name.
  FileView {
    path: look.themeFolder + "/theme.name"
    watchChanges: true
    printErrors: false
    onFileChanged: themeChanged.restart()
  }
  Timer { id: themeChanged; interval: 400; onTriggered: themeColours.reload() }

  // Type. The Mac sets San Francisco; this is the nearest face an Omarchy has.
  readonly property string family: "Adwaita Sans"
  readonly property string digits: "Adwaita Mono"
  readonly property int regular: 450
  readonly property int medium: 570
  readonly property int semibold: 650
  readonly property int bold: 690

  // Measures.
  readonly property real hairline: 0.5
  readonly property int titleBand: 52
  readonly property int cardInset: 8
  readonly property int cardRadius: 8
  readonly property int sidebarWidth: 236
  readonly property int sidebarInset: 10
  readonly property int rowHeight: 44
  readonly property int tile: 28
  readonly property int pageHeight: 361
  readonly property int pageLift: 80

  // Motion: the Mac's strong curve, and how long a thing takes.
  readonly property var strong: [0.23, 1, 0.32, 1, 1, 1]
  readonly property var stageCurve: [0.22, 0.9, 0.3, 1, 1, 1]
  readonly property int crossFade: 150
  readonly property int panelChange: 200
  readonly property int stateChange: 250
  readonly property int hoverIn: 120
  readonly property int hoverOut: 200
  readonly property int pressRelease: 120
}
