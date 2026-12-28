import Foundation

/// A Mac's words in a list's row and on its page, which every front end shows alike.
package enum MacWords {
  package static let sharing = String(localized: "Sharing", comment: "A Mac's row: a Mac that can be opened")
  package static let notSharing = String(localized: "Not sharing", comment: "A Mac's row: a Mac online but not shared")
  package static let offline = String(localized: "Offline", comment: "A Mac's row: a Mac the tailnet sees offline")
  package static let cantReach = String(
    localized: "Can't reach",
    comment: "A Mac's row: it didn't answer, and is shown neither online nor offline; it can still be opened"
  )
  package static let looking = String(localized: "Looking…", comment: "A Mac's row: a Mac not yet checked")
  package static let connecting = String(localized: "Connecting…", comment: "A Mac's row: the Mac being opened")
  package static let otherKey = String(
    localized: "Not the device you paired",
    comment: "A Mac's row: a paired Mac answering with another key"
  )
  package static let offlineHint = String(
    localized: "Offline. Wake it, or check Tailscale.",
    comment: "An offline Mac: under the pointer on its row, and under its name on its page on iOS, over Try Again"
  )
  package static let openHere = String(
    localized: "Open here",
    comment: "A Mac's row: the Mac open in Echo on this device"
  )
  package static let open = String(
    localized: "Open",
    comment: "A Mac's row, its page on the Mac, and File's item, ⌘O: opens a Mac here"
  )
  package static let switchTo = String(
    localized: "Switch",
    comment: "A Mac's row, and its page on the Mac: leaves the Mac open here and opens this one instead"
  )
  package static let show = String(
    localized: "Show",
    comment: "A Mac's row: shows the Mac open here"
  )
  package static let check = String(
    localized: "Check…",
    comment: "A Mac's row, and its page on the Mac: opens a Mac that answered with another key, which explains"
  )
  package static let offlineWakeIt = String(
    localized: "Offline. Wake it, or check Tailscale on it.",
    comment: "A Mac's page: under its name, for a Mac offline; Look Again is under it"
  )
  package static let notSharingTurnOn = String(
    localized: "Turn on \(SettingLabelWords.shareThisMac) on it to open it.",
    comment: "A Mac's page: under its name, for a Mac that isn't shared; Look Again is under it"
  )
  package static let openedYesterday = String(
    localized: "Last opened yesterday",
    comment: "A Mac's page: under Open, when the Mac was last opened from this device"
  )
  package static let reachedOverTailscale = String(
    localized: "Reached over Tailscale",
    comment: "A Mac's page: under its name, when it was found on the tailnet"
  )
  package static let onThisNetwork = String(
    localized: "On this network",
    comment: "A Mac's page: under its name, when it was found on the local network"
  )

  package static let yourMacs = String(
    localized: "Your Devices",
    comment: "The list of the person's Macs: its title in the sidebar and the panel"
  )
  package static let lookingForMacs = String(
    localized: "Looking for your devices…",
    comment: "The list of Macs, and the page for adding a Mac: while a look finds none yet"
  )
  package static let addMacTitle = String(localized: "Add a Device", comment: "On iOS: the page for adding a Mac")
  package static let addMac = String(
    localized: "Add a Device…",
    comment: "Menu bar on iOS: File, ⌘N, and Actions there: opens the sheet for adding a Mac"
  )
  package static let pair = String(
    localized: "Pair…",
    comment: """
      On the Mac: the sidebar's row after Your Devices, the panel's button under an empty list, File's item, ⌘N, and \
      Actions: opens the pair page
      """
  )
  package static let addFirstMac = String(
    localized: "Add your first device",
    comment: "The home on iOS: the title while this device knows no Mac"
  )
  package static let lookAgain = String(localized: "Look Again", comment: "Looks for the Macs again")
  package static let lookingAgain = String(
    localized: "Looking…",
    comment: "A Mac's page and the pair page: in Look Again's place, while a look is under way"
  )

  package static let forget = String(localized: "Forget", comment: "Forgets a Mac, after asking")
  package static let forgetAsking = String(
    localized: "Forget…",
    comment: "A Mac's page on the Mac, and its row's menu in the sidebar: forgets the Mac, after asking"
  )
  package static let lastOpened = String(
    localized: "Last opened",
    comment: "A paired Mac's page: before when it was last opened from this device"
  )
  package static let address = String(
    localized: "Address",
    comment: "A paired Mac's page: before the name or address the Mac is reached at"
  )

  package static func forgetQuestion(_ name: String) -> String {
    String(localized: "Forget \(name)?", comment: "Asked before forgetting a Mac; the name is the Mac's")
  }
  package static let dontLetOpen = String(
    localized: "Don't Let It Open This Mac",
    comment: """
      The item that removes a device's pairing, in its row's menu in the Mac's Settings › Devices, as messages on that \
      device name it: without its …
      """
  )

  package static let turnOnSharing = String(
    localized: "Turn on sharing there to open it.",
    comment: "A Mac's row: a Mac not sharing, under the pointer, in the one line under its name"
  )

  package static func asksToAllow(here: Here) -> String {
    String(
      localized: "It will ask someone there to allow \(here.named).",
      comment: "Under Open, on the page of a Mac never paired; the name is this device, as \"this Mac\""
    )
  }

  package static func notOpened(_ here: Here) -> String {
    String(
      localized: "Not opened from \(here.named) yet",
      comment: "Under Open, on the page of a paired Mac never opened from this device, named as \"this Mac\""
    )
  }

  package static func openedToday(_ time: String) -> String {
    String(
      localized: "Last opened today at \(time)",
      comment: "A Mac's page: under Open, when the Mac was last opened from this device; the time is today's"
    )
  }

  package static func openedOn(_ day: String) -> String {
    String(
      localized: "Last opened on \(day)",
      comment: "A Mac's page: under Open, when the Mac was last opened from this device; a weekday or a date"
    )
  }

  package static let notYet = String(
    localized: "Not yet",
    comment: "A Mac's page: beside Last opened, for a Mac never opened from this device"
  )
  package static let yesterday = String(
    localized: "Yesterday",
    comment: "A Mac's page: beside Last opened, for a Mac last opened the day before"
  )
  package static let openedJustNow = String(
    localized: "opened just now",
    comment: "A Mac's row: after its state and a dot, when it was last opened from this device under a minute ago"
  )
  package static let openedYesterdayShort = String(
    localized: "opened yesterday",
    comment: "A Mac's row: after its state and a dot, when it was last opened from this device"
  )

  package static func todayAt(_ time: String) -> String {
    String(
      localized: "Today at \(time)",
      comment: "A Mac's page: beside Last opened, for a Mac last opened today; the time is today's"
    )
  }

  package static func opened(minutesAgo minutes: Int) -> String {
    String(
      localized: "opened \(minutes)\u{00A0}min ago",
      comment: "A Mac's row: after its state and a dot, when it was last opened from this device, this many minutes ago"
    )
  }

  package static func opened(hoursAgo hours: Int) -> String {
    String(
      localized: "opened \(hours)\u{00A0}h ago",
      comment:
        "A Mac's row: after its state and a dot, when it was last opened from this device, this many hours ago today"
    )
  }

  package static func opened(_ day: String) -> String {
    String(
      localized: "opened \(day)",
      comment: "A Mac's row: after its state and a dot, when it was last opened from this device; a weekday or a date"
    )
  }
}
