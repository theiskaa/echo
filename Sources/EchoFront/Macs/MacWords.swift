import Foundation

/// A Mac's words in a list's row and on its page, which every front end shows alike.
package enum MacWords {
  package static let sharing = String(localized: "Sharing", comment: "A Mac's row: a Mac that can be opened")
  package static let notSharing = String(localized: "Not sharing", comment: "A Mac's row: a Mac online but not shared")
  package static let offline = String(localized: "Offline", comment: "A Mac's row: a Mac the tailnet sees offline")
  package static let cantReach = String(
    localized: "Can't reach",
    comment: "A Mac's row: a paired Mac that didn't answer, shown neither online nor offline; it can still be opened"
  )
  package static let looking = String(localized: "Looking…", comment: "A Mac's row: a Mac not yet checked")
  package static let connecting = String(localized: "Connecting…", comment: "A Mac's row: the Mac being opened")
  package static let otherKey = String(
    localized: "Not the Mac you paired",
    comment: "A Mac's row: a paired Mac answering with another key"
  )
  package static let offlineHint = String(
    localized: "Offline. Wake it, or check Tailscale.",
    comment: "A Mac's row: an offline Mac, under the pointer"
  )
  package static let openHere = String(
    localized: "Open here",
    comment: "A Mac's row: the Mac open in Echo on this device"
  )
  package static let open = String(localized: "Open", comment: "A Mac's row: opens a Mac here")
  package static let switchTo = String(
    localized: "Switch",
    comment: "A Mac's row: leaves the Mac open here and opens this one instead"
  )
  package static let show = String(localized: "Show", comment: "A Mac's row: shows the Mac open here")
  package static let check = String(
    localized: "Check…",
    comment: "A Mac's row: opens a Mac that answered with another key, which explains"
  )
  package static let offlineButton = String(
    localized: "Offline",
    comment: "A Mac's page: Open, for a Mac offline"
  )
  package static let notSharingButton = String(
    localized: "Not Sharing",
    comment: "A Mac's page: Open, for a Mac that isn't shared"
  )
  package static let offlineWakeIt = String(
    localized: "Offline. Wake it, or check Tailscale on it.",
    comment: "A Mac's page: under its name, for a Mac offline; Look Again is under it"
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
    localized: "Your Macs",
    comment: "The list of the person's Macs: its title in the sidebar and the panel"
  )
  package static let lookingForMacs = String(
    localized: "Looking for your Macs…",
    comment: "The list of Macs, and the page for adding a Mac: while a look finds none yet"
  )
  package static let addMacTitle = String(localized: "Add a Mac", comment: "The page for adding a Mac")
  package static let lookAgain = String(localized: "Look Again", comment: "Looks for the Macs again")
  package static let lookingAgain = String(
    localized: "Looking…",
    comment: "A Mac's page: in Look Again's place, while a look is under way"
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

  package static func turnOnSharing(_ name: String) -> String {
    String(
      localized: "Turn on sharing on \(name) to open it",
      comment: "A Mac's row: a Mac not sharing, under the pointer; the name is that Mac's"
    )
  }

  package static func open(_ name: String) -> String {
    String(localized: "Open \(name)", comment: "A Mac's page: opens the Mac; the name is that Mac's")
  }

  package static func show(_ name: String) -> String {
    String(
      localized: "Show \(name)",
      comment: "A Mac's page: shows the Mac open here; the name is that Mac's"
    )
  }

  package static func asksToAllow(_ name: String, here: Here) -> String {
    String(
      localized: "Opening it asks \(name) to allow \(here.named).",
      comment: """
        Under Open, on the page of a Mac never paired; the first name is that Mac's, the second this device, as "this \
        Mac"
        """
    )
  }

  /// What the page of a Mac never paired says when it was found on Tailscale, so the person may be far from it: that
  /// opening it asks the Mac, and that Allow is clicked there.
  ///
  /// - Parameters:
  ///   - name: The Mac's name, in a sentence.
  ///   - here: This device.
  /// - Returns: "Opening it asks Office to allow this iPhone. Click Allow on Office when you're there."
  static func asksToAllowThere(_ name: String, here: Here) -> String {
    String(
      localized: "Opening it asks \(name) to allow \(here.named). Click Allow on \(name) when you're there.",
      comment: """
        Under Open, on the page of a Mac never paired that was found on Tailscale, so the person may be away from it; \
        the first and last names are that Mac's, the second this device, as "this iPhone"
        """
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
