import Foundation

/// A Mac's words in a list's row and on its page, which every front end shows alike.
package enum MacWords {
  package static let sharing = String(localized: "Sharing", comment: "Panel: a Mac that can be opened")
  package static let notSharing = String(localized: "Not sharing", comment: "Panel: a Mac online but not shared")
  package static let offline = String(localized: "Offline", comment: "Panel: a Mac the tailnet sees offline")
  package static let cantReach = String(
    localized: "Can't reach",
    comment: "Panel: a paired Mac that didn't answer and that nothing shows online or offline; it can still be opened"
  )
  package static let looking = String(localized: "Looking…", comment: "Panel: a Mac not yet checked")
  package static let connecting = String(localized: "Connecting…", comment: "Panel: the Mac being opened")
  package static let otherKey = String(
    localized: "Not the Mac you paired",
    comment: "Panel: a paired Mac answering with another key"
  )
  package static let offlineHint = String(
    localized: "Offline. Wake it, or check Tailscale.",
    comment: "Panel: an offline Mac's row, under the pointer"
  )
  package static let openHere = String(localized: "Open here", comment: "Panel: the Mac open in Echo on this Mac")
  package static let open = String(localized: "Open", comment: "Panel: opens a Mac here")
  package static let switchTo = String(
    localized: "Switch",
    comment: "Panel: leaves the Mac open here and opens this one instead"
  )
  package static let show = String(localized: "Show", comment: "Panel: brings the window of the Mac open here forward")
  package static let check = String(
    localized: "Check…",
    comment: "Panel: opens a Mac that answered with another key, which explains"
  )
  package static let offlineButton = String(
    localized: "Offline",
    comment: "Main window: Open, on the page of a Mac offline"
  )
  package static let notSharingButton = String(
    localized: "Not Sharing",
    comment: "Main window: Open, on the page of a Mac that isn't shared"
  )
  package static let wakeIt = String(
    localized: "Wake it, or check Tailscale.",
    comment: "Main window: under Open, on the page of a Mac offline"
  )
  package static let openedYesterday = String(
    localized: "Last opened yesterday",
    comment: "Main window: under Open, when the Mac was last opened from this one"
  )
  package static let reachedOverTailscale = String(
    localized: "Reached over Tailscale",
    comment: "Main window: under a Mac's name, when it was found on the tailnet"
  )
  package static let onThisNetwork = String(
    localized: "On this network",
    comment: "Main window: under a Mac's name, when it was found on the local network"
  )

  package static func turnOnSharing(_ name: String) -> String {
    String(
      localized: "Turn on sharing on \(name) to open it",
      comment: "Panel: a Mac not sharing, under the pointer; the name is that Mac's"
    )
  }

  package static func open(_ name: String) -> String {
    String(localized: "Open \(name)", comment: "Main window: opens the Mac whose page shows; the name is that Mac's")
  }

  package static func show(_ name: String) -> String {
    String(
      localized: "Show \(name)",
      comment: "Main window: shows the Mac open here on the card; the name is that Mac's"
    )
  }

  package static func asksToAllow(_ name: String, here: Here) -> String {
    switch here {
    case .mac:
      String(
        localized: "Opening it asks \(name) to allow this Mac.",
        comment: "Main window: under Open, on the page of a Mac never paired; the name is that Mac's"
      )
    case .iPad:
      String(
        localized: "Opening it asks \(name) to allow this iPad.",
        comment: "iPad: under Open, on the page of a Mac never paired; the name is that Mac's"
      )
    }
  }

  package static func notOpened(_ here: Here) -> String {
    switch here {
    case .mac:
      String(
        localized: "Not opened from this Mac yet",
        comment: "Main window: under Open, on the page of a paired Mac never opened from this one"
      )
    case .iPad:
      String(
        localized: "Not opened from this iPad yet",
        comment: "iPad: under Open, on the page of a paired Mac never opened from this iPad"
      )
    }
  }

  package static func openedToday(_ time: String) -> String {
    String(
      localized: "Last opened today at \(time)",
      comment: "Main window: under Open, when the Mac was last opened from this one; the time is today's"
    )
  }

  package static func openedOn(_ day: String) -> String {
    String(
      localized: "Last opened on \(day)",
      comment: "Main window: under Open, when the Mac was last opened from this one; a weekday or a date"
    )
  }
}
