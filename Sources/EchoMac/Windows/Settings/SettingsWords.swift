import Foundation

/// Settings' and Setup's words.
enum SettingsWords {
  static let title = String(localized: "Settings", comment: "The Settings window's title")
  static let sections = String(localized: "Settings sections", comment: "Settings: VoiceOver's name for the sidebar")
  static let search = String(localized: "Search", comment: "Settings: the search at the top of the sidebar")
  static let clearSearch = String(localized: "Clear", comment: "Settings: VoiceOver's name for emptying the search")
  static let noResults = String(
    localized: "No Results",
    comment: "Settings: the sidebar when nothing matches the search"
  )
  static let previousSection = String(
    localized: "Previous Section",
    comment: "Settings: turns to the section above the one shown in the sidebar"
  )
  static let nextSection = String(
    localized: "Next Section",
    comment: "Settings: turns to the section below the one shown in the sidebar"
  )
  static let sharing = String(localized: "Sharing", comment: "Settings › Sharing: the group of its switches")
  static let otherSharing = String(localized: "Sharing", comment: "Settings: another Mac found that is shared")
  static let sharingLead = String(
    localized: "Who can see and use this Mac, and what Echo needs from macOS.",
    comment: "Settings: under Sharing's title"
  )
  static let macsLead = String(
    localized: "The Macs that open this one, and the ones it opens.",
    comment: "Settings: under Macs' title"
  )
  static let pictureLead = String(
    localized: "How the other Mac’s screen is shown here.",
    comment: "Settings: under Picture's title"
  )
  static let keyboardLead = String(
    localized: "Your shortcut for control, and which keys go across.",
    comment: "Settings: under Keyboard's title"
  )
  static let nameDetail = String(
    localized: "Your other Macs see this name and icon.",
    comment: "Settings › Sharing: under this Mac's name"
  )
  static let permissions = String(localized: "Permissions", comment: "Settings › Sharing: the group of permissions")
  static let whileWatching = String(localized: "While you watch", comment: "Settings › Picture: the group of rows")

  static func appVersion(_ version: String) -> String {
    String(localized: "Echo \(version)", comment: "Settings: the app and its version, at the sidebar's foot")
  }
  static let shareDetail = String(
    localized: "Your approved Macs can see and use it.",
    comment: "Settings: what sharing does"
  )
  static let newMacs = String(localized: "New Macs can", comment: "Settings: what a new Mac may do")
  static let newMacsDetail = String(
    localized: "Each new Mac still asks you first.",
    comment: "Settings: under New Macs can"
  )
  static let watchAndControl = String(localized: "Watch and control", comment: "Settings: New Macs can")
  static let onlyWatch = String(localized: "Only watch", comment: "Settings: New Macs can")
  static let screenRecording = String(
    localized: "Screen & System Audio Recording",
    comment: "A permission, as System Settings names it"
  )
  static let screenRecordingDetail = String(
    localized: "So your other Macs can see this screen.",
    comment: "What Screen Recording is for"
  )
  static let accessibility = String(
    localized: "Accessibility",
    comment: "A permission, as System Settings names it before macOS 27"
  )
  static let deviceControl = String(
    localized: "Device Control and Data Access",
    comment: "Accessibility, as System Settings names it from macOS 27"
  )
  static let accessibilityDetail = String(
    localized: "So they can click and type here, and ⌘Space reaches them.",
    comment: "What Accessibility is for"
  )
  static let off = String(
    localized: "Off. Turn on Echo in Privacy & Security.",
    comment: "A permission asked for and still off"
  )
  static let offReopen = String(
    localized: "Off. Turn on Echo in Privacy & Security, then reopen.",
    comment: "Screen Recording asked for and not yet seen as on"
  )
  // An entry left by an Echo signed differently looks on, but no longer counts.
  static let alreadyOn = String(
    localized: "Already on there? Remove Echo with −, then add it again.",
    comment: "Under a permission that is off: the rarer fix"
  )
  static let reopen = String(localized: "Reopen", comment: "Reopens Echo")
  static let on = String(localized: "On", comment: "A permission that is allowed")
  static let allow = String(localized: "Allow…", comment: "Asks for a permission")
  static let openAtLogin = String(localized: "Open at login", comment: "Settings switch")
  static let openAtLoginDetail = String(
    localized: "Keeps Echo ready in the menu bar.",
    comment: "Settings: under Open at login"
  )
  static let noRemembered = String(
    localized: "None yet. A Mac you allow from the prompt is listed here.",
    comment: "Settings: no remembered Macs"
  )
  static let rememberedTitle = String(
    localized: "Allowed to open this Mac",
    comment: "Settings: the Macs that may open this one"
  )
  static let othersTitle = String(localized: "Other Macs", comment: "Settings: the other Macs found")
  static let openedTitle = String(localized: "Opened from this Mac", comment: "Settings: the Macs this one opens")
  static let noOpened = String(
    localized: "None yet. A Mac you open from the menu bar is listed here once paired.",
    comment: "Settings: no Mac opened from this one"
  )
  static let openedFootnote = String(
    localized: "This Mac opens these as paired. Forget one whose Echo was installed again, then open it to pair again.",
    comment: "Settings: under the Macs this one opens"
  )
  static let forgetOpenedDetail = String(
    localized:
      "If Echo was installed again there, opening it pairs again with a code. Otherwise forget this Mac there too.",
    comment: "Settings: what forgetting a Mac this one opens does"
  )
  static let noOthers = String(
    localized: "None found. Echo looks on Tailscale and your local network.",
    comment: "Settings: no other Mac found"
  )
  static let rememberedFootnote = String(
    localized: """
      These Macs open this one without asking. Forget one and it has to ask again. With Sound on, a Mac hears \
      everything this Mac plays: other apps, alerts and calls too. With Unlock on, a device can type this Mac's \
      password at its lock screen; Echo never keeps the password.
      """,
    comment: "Settings: under the remembered Macs; Sound is the switch on each that lets it hear this Mac"
  )
  static let sound = String(
    localized: "Sound",
    comment: "Settings: the switch on a remembered Mac that lets it hear what this Mac plays"
  )

  static let soundOn = String(localized: "Sound on", comment: "Settings: a remembered Mac may hear this Mac")
  static let soundOff = String(localized: "Sound off", comment: "Settings: a remembered Mac may not hear this Mac")

  static let unlock = String(
    localized: "Unlock",
    comment: "Settings: the switch on a remembered device that lets it unlock this Mac from its lock screen"
  )

  static let unlockOn = String(localized: "Unlock on", comment: "Settings: a remembered device may unlock this Mac")
  static let unlockOff = String(
    localized: "Unlock off",
    comment: "Settings: a remembered device may not unlock this Mac"
  )

  static func letUnlock(_ name: String) -> String {
    String(
      localized: "Let \(name) unlock this Mac",
      comment: "Settings: what VoiceOver calls the Unlock switch on a remembered device"
    )
  }

  static func letHear(_ name: String) -> String {
    String(
      localized: "Let \(name) hear this Mac",
      comment: "Settings: what VoiceOver calls the Sound switch on a remembered Mac"
    )
  }
  static let canControl = String(localized: "Can control", comment: "Settings: a remembered Mac")
  static let canWatch = String(localized: "Can watch", comment: "Settings: a remembered Mac")
  static let reopening = String(localized: "Reopening…", comment: "Settings: Echo is opening again")
  static let needsApplications = String(
    localized: "Echo needs to be in Applications for this.",
    comment: "Settings: Open at login couldn't change"
  )
  static let showInFinder = String(localized: "Show in Finder", comment: "Settings: shows Echo in Finder")
  static let loginWaits = String(
    localized: "Echo won't open at login until it's allowed in Login Items.",
    comment: "Settings: Open at login is on but waits for approval in System Settings"
  )
  static let openLoginItems = String(
    localized: "Open Login Items",
    comment: "Settings: opens Login Items in System Settings"
  )
  static let sharingCouldntStart = String(
    localized: "Sharing couldn't start. Quit other copies of Echo.",
    comment: "Setup and Settings, under the share switch, and the pairing sheet, in one line; Try Again is beside it"
  )
  static let tryAgain = String(localized: "Try Again", comment: "Setup, Settings, pairing sheet: starts it again")
  static let forgetDetail = String(
    localized: "It has to ask again, and be allowed here, before it opens this Mac.",
    comment: "Settings: what forgetting a Mac does"
  )

  static func more(_ name: String) -> String {
    String(
      localized: "More for \(name)",
      comment: "Settings: what VoiceOver calls the menu on a remembered device's card, which holds Forget"
    )
  }

  static let showStats = String(localized: "Show stats", comment: "Settings switch")
  static let showStatsDetail = String(
    localized: "Delay, frames, size and data over the picture.",
    comment: "Settings: under Show stats"
  )
  static let saveEnergyDetail = String(
    localized: "Fewer frames in Low Power Mode or Low Data Mode.",
    comment: "Settings: under Save Energy"
  )
  static func saveEnergyNote(frames: Int) -> String {
    String(
      localized: """
        In Low Power Mode or Low Data Mode, the other Mac's picture shows up to \(frames) frames a second, and in Low \
        Data Mode its sound takes less data. If this Mac gets warm, Echo slows the picture even with Save Energy off.
        """,
      comment: "Settings: Picture footnote, under Save Energy; the number is the most frames a second"
    )
  }

  static let checksForUpdates = String(
    localized: "Check for updates automatically",
    comment: "Settings switch, in About"
  )
  static let checksForUpdatesDetail = String(
    localized: """
      Once a day, when the window opens. One you downloaded installs by itself while this Mac is shared and not in \
      use.
      """,
    comment: "Settings: under Check for updates automatically; one is an update"
  )
  static let systemShortcuts = String(localized: "Send system shortcuts", comment: "Settings switch")
  static let systemShortcutsDetail = String(
    localized: "⌘Space, ⌘Tab and Mission Control go to the other Mac.",
    comment: "Settings: under Send system shortcuts"
  )
  static let zoomToTypeDetail = String(
    localized: "Where the other Mac's text is too small to read, typing zooms in on where you type.",
    comment: "Settings: under Zoom to Type"
  )
  static func shortcutsOn(_ permission: String) -> String {
    String(
      localized: "Sending system shortcuts needs \(permission) on this Mac. It is on.",
      comment: "Settings: Keyboard footnote, with Accessibility's name in System Settings"
    )
  }

  static func shortcutsOff(_ permission: String) -> String {
    String(
      localized: "Sending system shortcuts needs \(permission) on this Mac. Turn it on in Sharing.",
      comment: "Settings: Keyboard footnote, with Accessibility's name in System Settings"
    )
  }
}
