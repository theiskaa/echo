import EchoFront
import EchoUI
import Foundation

/// The menu bar item's and panel's words.
enum MenuWords {
  static let title = String(localized: "Echo", comment: "The menu bar item’s name")
  static let checkUpdates = String(
    localized: "Check for Updates…",
    comment: "Panel and main menu: checks for a newer Echo, on the update card"
  )
  static let sharingOn = String(
    localized: "On. Approved devices can open it.",
    comment: "Panel: what sharing means while on"
  )
  static let sharingOff = String(
    localized: "Off. No other device can see it.",
    comment: "Panel: what sharing means while off"
  )
  static let noMacsTitle = String(localized: "No devices to open yet", comment: "Panel: the Mac list is empty")
  static let noMacsDetail = String(
    localized: "On the device you want to see, open Echo and turn on \(SettingLabelWords.shareThisMac.unbroken).",
    comment: "Panel: what to do when the Mac list is empty"
  )
  static let openEcho = String(localized: "Open Echo", comment: "Panel: brings Echo’s window forward")
  static let reopenFailed = String(
    localized: "Echo couldn’t open again. Quit it, then open it yourself.",
    comment: "Settings and the introduction: Reopen failed"
  )
  static let sharingCouldntStart = String(
    localized: "Sharing couldn’t start",
    comment: "Panel: the title of the problem when sharing couldn't start"
  )
  static let anotherCopy = String(
    localized: "Another copy of Echo may be open, here or in another account. Quit it, then try again.",
    comment: "Panel: why sharing couldn't start, and what to do"
  )
  static let tryAgain = String(localized: "Try Again", comment: "Panel: starts sharing again after it couldn’t start")
  static let pairAgainTitle = String(
    localized: "Pair your devices again",
    comment: "Panel: the title of the problem when the Macs paired before must pair again"
  )
  static let pairAgainDetail = String(
    localized: "Echo keeps this Mac’s key safer now, so earlier pairings ended.",
    comment: "Panel: why the Macs paired before must pair again"
  )
  static let listLostDetail = String(
    localized: "This Mac’s list of paired devices was lost, so earlier pairings ended.",
    comment: "Panel: why the Macs paired before must pair again, when the saved list was gone or couldn't be trusted"
  )
  static let listLost = String(
    localized: """
      This Mac’s list of paired devices was lost, so Echo started a new one. On each computer that lists this Mac, \
      remove this Mac with the ⋯ menu beside it in Settings › Devices, then pair again.
      """,
    comment: "Settings and the introduction: the saved list of paired Macs was gone or couldn't be trusted at launch"
  )
  static let choicesUnread = String(
    localized: "Echo couldn’t read its settings at launch. Check them in Settings.",
    comment: "Panel and Settings: macOS didn't give back the saved choices, so some may read as new"
  )
  static let showMacs = String(
    localized: "Show Devices",
    comment: "Panel: opens Echo's window, which lists the Macs nearby to pair with"
  )
  static let done = String(localized: "Done", comment: "Panel: puts away that the Macs must pair again")
  static let couldntReopen = String(
    localized: "Echo couldn’t reopen",
    comment: "Panel: the title of the problem when Reopen failed"
  )
  static let quitAndOpen = String(
    localized: "Quit it, then open it again.",
    comment: "Panel: what to do when Reopen failed"
  )
  static let inUse = String(
    localized: "In use by another device",
    comment: "Menu bar item, spoken: someone uses this Mac"
  )
  static let off = String(localized: "Not sharing", comment: "Menu bar item, spoken: sharing is off")
  static let stop = String(localized: "Stop", comment: "Panel: ends the session of the Mac using this one")
  static let stopSound = String(
    localized: "Stop Sound",
    comment: "Panel: stops the sound the Mac using this one hears, until it asks again"
  )
  static let hearsSound = String(
    localized: "Hears this Mac’s sound",
    comment: "Panel: under the Mac using this one, while it hears what this Mac plays"
  )

  static func more(_ count: Int) -> String {
    count == 1
      ? String(localized: "1 more is in Echo", comment: "Panel: under the Macs listed, the one only the window lists")
      : String(
        localized: "\(count) more are in Echo",
        comment: "Panel: under the Macs listed, how many only the window lists"
      )
  }

  static func hearing(_ name: String) -> String {
    String(
      localized: "In use by \(name), which hears this Mac’s sound",
      comment: "Menu bar item, spoken: another Mac uses this one and hears what it plays"
    )
  }
  static let visiting = String(
    localized: "Showing another device",
    comment: "Menu bar item, spoken: this Mac shows another one"
  )
  static let quit = String(localized: "Quit Echo", comment: "Panel: quits the app")

  static let controlling = String(
    localized: "Controlling",
    comment: "Main window, under this Mac: what the Mac using it does, under its name"
  )
  static let watching = String(
    localized: "Watching",
    comment: "Main window, under this Mac: what the Mac using it does, under its name"
  )
  static let connected = String(
    localized: "Connected",
    comment: "Main window, under this Mac: the Mac using it sees no picture yet, under its name"
  )

  static func controlling(since time: String) -> String {
    String(localized: "Controlling · since \(time)", comment: "Panel: a Mac controlling this one, and since when")
  }

  static func watching(since time: String) -> String {
    String(localized: "Watching · since \(time)", comment: "Panel: a Mac watching this one, and since when")
  }
}
