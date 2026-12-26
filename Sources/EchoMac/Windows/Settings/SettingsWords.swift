import EchoFront
import EchoUI
import Foundation

/// Settings' words, some of which the introduction and the banner say too.
enum SettingsWords {
  static let title = String(localized: "Settings", comment: "The Settings window's title")
  static let sections = String(localized: "Settings sections", comment: "Settings: VoiceOver's name for the sidebar")
  static let back = String(localized: "Back", comment: "Settings: goes back to the page seen before")
  static let forward = String(localized: "Forward", comment: "Settings: goes forward to the page Back left")
  static let isShared = String(
    localized: "Shared",
    comment: "Settings' sidebar: under this Mac's name, while it is shared"
  )
  static let notShared = String(
    localized: "Not shared",
    comment: "Settings' sidebar: under this Mac's name, while it isn't shared"
  )
  static let problem = String(
    localized: "Problem",
    comment: "Settings' sidebar: under this Mac's name, while its page says what is wrong; about ten letters fit"
  )
  static let updating = String(
    localized: "Updating…",
    comment: "Settings' sidebar: under this Mac's name, while an install hands sharing over; about ten letters fit"
  )
  static let needsPermission = String(
    localized: "Echo needs a permission",
    comment: "Settings' sidebar: what the dot beside Permissions means, as a tooltip and for VoiceOver"
  )
  static let lookDetail = String(
    localized: "Your other devices see this name and icon.",
    comment: "Settings › This Mac: under this Mac's name"
  )

  /// Where this Mac stands, under its name on its page: whether it is shared, then more on that.
  static func standing(_ shared: String, _ more: String) -> String {
    String(
      localized: "\(shared) · \(more)",
      comment: "Settings › This Mac: under this Mac's name, Shared or Not shared, then how many devices can open it"
    )
  }

  /// How many devices can open this Mac while it is shared.
  ///
  /// - Parameter count: The paired devices that open it without asking.
  /// - Returns: The words.
  static func canOpen(_ count: Int) -> String {
    switch count {
    case 0:
      String(
        localized: "No device can open it without asking",
        comment: "Settings › This Mac: shared, with no device paired, or only ones that have to ask"
      )
    case 1:
      String(localized: "1 device can open it", comment: "Settings › This Mac: shared, with one device paired")
    default:
      String(
        localized: "\(count) devices can open it",
        comment: "Settings › This Mac: shared, with the number of paired devices that can open it, two or more"
      )
    }
  }

  static let noneCanOpen = String(
    localized: "No device can open it",
    comment: "Settings › This Mac: after Not shared, under this Mac's name"
  )
  static let hasProblem = String(
    localized: "There is a problem",
    comment: "Settings › This Mac: after Shared or Not shared, while the row under the switch says what is wrong"
  )
  static let shareDetail = String(
    localized: "Lets devices you approved open it.",
    comment: "Settings › This Mac: under Share this Mac"
  )
  static let newDevices = String(
    localized: "New Devices",
    comment: "Settings › This Mac: over the card that pairs an iPhone or iPad and the one of what new devices can do"
  )
  static let whatEchoNeeds = String(
    localized: "What Echo Needs from macOS",
    comment: "Settings › Permissions: over the permissions"
  )
  static let newMacs = String(localized: "New devices can", comment: "Settings: what a new device may do")
  static let newMacsDetail = String(
    localized: "Each new one still asks you first.",
    comment: "Settings: under New devices can"
  )
  static let watchAndControl = String(localized: "Watch and control", comment: "Settings: New devices can")
  static let watch = String(
    localized: "Watch",
    comment: "Settings: New devices can; a paired device's chip; and beside Control where the status color shows"
  )
  static let control = String(
    localized: "Control",
    comment: "Settings: a paired device's chip, and beside Watch where the status color shows"
  )
  static let screenRecording = String(
    localized: "Screen & System Audio Recording",
    comment: "A permission, as System Settings names it"
  )
  static let screenRecordingDetail = String(
    localized: "So your other devices can see this screen.",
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
  static let cantBeSeen = String(
    localized: "Others can't see this Mac. Reopen Echo to fix it.",
    comment: "Screen Recording on, but macOS refuses the picture until Echo reopens; the button Reopen is beside it"
  )
  // An entry left by an Echo signed differently looks on, but no longer counts.
  static let alreadyOn = String(
    localized: "Already on? Remove Echo with −, then add it again.",
    comment: "Under a permission that is off: the rarer fix"
  )
  static let reopen = String(localized: "Reopen", comment: "Reopens Echo")
  static let on = String(localized: "On", comment: "A permission that is allowed")
  static let changeInSystemSettings = String(
    localized: "Change in System Settings…",
    comment: "Settings › Permissions: the help of On, which opens the permission's list in System Settings"
  )
  static let allow = String(localized: "Allow…", comment: "Asks for a permission")
  static let statusColor = String(
    localized: "Status Color",
    comment: "Settings › General: over where the color shows and the colors to choose, and VoiceOver's name for them"
  )
  static let inMenuBar = String(
    localized: "Menu bar",
    comment: "Settings › General: under a small drawing of Echo's icon in the menu bar, on the status color"
  )
  static let controlledMac = String(
    localized: "A Mac you control",
    comment: "Settings › General: under a small drawing of a Mac's picture with the status color round it"
  )
  static let watchOrControl = String(
    localized: "Watch or control",
    comment: "Settings › General: under a small drawing of the switch between Watch and Control"
  )
  static let whoIsUsing = String(
    localized: "Who is using this Mac",
    comment: "Settings › General: under a small drawing of the device using this Mac, on the status color"
  )
  static let sampleDevice = String(
    localized: "iPhone",
    comment: "Settings › General: the device in the small drawing of who is using this Mac"
  )
  static let statusColorSpoken = String(
    localized: "Shows in the menu bar, round a Mac you control, on Control, and behind who is using this Mac.",
    comment: "Settings › General: what VoiceOver reads for the four small drawings of where the status color shows"
  )

  /// A colour's name under its tile: as under the pointer, but for the one macOS chooses, which has room for a word.
  ///
  /// - Parameter color: The colour.
  /// - Returns: Its name.
  static func shortName(of color: StatusColor) -> String {
    switch color {
    case .system: String(localized: "macOS", comment: "Status color: under the tile of the color chosen in macOS")
    case .blue, .purple, .pink, .red, .orange, .yellow, .green, .graphite: name(of: color)
    }
  }

  /// A colour's name, under the pointer and for VoiceOver.
  ///
  /// - Parameter color: The colour.
  /// - Returns: Its name.
  static func name(of color: StatusColor) -> String {
    switch color {
    case .system: String(localized: "Same as macOS", comment: "Status color: the accent color chosen in macOS")
    case .blue: String(localized: "Blue", comment: "Status color")
    case .purple: String(localized: "Purple", comment: "Status color")
    case .pink: String(localized: "Pink", comment: "Status color")
    case .red: String(localized: "Red", comment: "Status color")
    case .orange: String(localized: "Orange", comment: "Status color")
    case .yellow: String(localized: "Yellow", comment: "Status color")
    case .green: String(localized: "Green", comment: "Status color")
    case .graphite: String(localized: "Graphite", comment: "Status color")
    }
  }

  static let startup = String(localized: "Startup", comment: "Settings › General: over Open at login")
  static let openAtLogin = String(localized: "Open at login", comment: "Settings switch")
  static let openAtLoginDetail = String(
    localized: "Keeps Echo ready in the menu bar.",
    comment: "Settings: under Open at login"
  )
  static let pairedDevices = String(
    localized: "Paired with This Mac",
    comment: "Settings › Devices: over the paired devices"
  )
  static let noMacs = String(localized: "No devices yet", comment: "Settings › Devices: nothing is paired")
  static let noMacsDetail = String(
    localized: "Pair an iPhone or iPad here, or a Mac in Echo's main window.",
    comment: "Settings › Devices: under No devices yet"
  )

  static let opensWithoutAsking = String(
    localized: "Opens this Mac without asking",
    comment: "Settings › Devices: under the name of a device allowed to open this Mac"
  )

  /// What a device allowed to open this Mac may do on it, which VoiceOver reads for its chips.
  ///
  /// - Parameters:
  ///   - controls: Whether it may control it, or only watch.
  ///   - unlocks: Whether it may unlock it, which only one that may control it can.
  ///   - hears: Whether it may hear it.
  /// - Returns: The line.
  static func mayDo(controls: Bool, unlocks: Bool, hears: Bool) -> String {
    switch (controls, unlocks, hears) {
    case (false, _, false):
      String(localized: "Can watch", comment: "Settings › Devices: what a device may do")
    case (false, _, true):
      String(localized: "Can watch, with sound", comment: "Settings › Devices: what a device may do")
    case (true, false, false):
      String(localized: "Can control", comment: "Settings › Devices: what a device may do")
    case (true, false, true):
      String(localized: "Can control, with sound", comment: "Settings › Devices: what a device may do")
    case (true, true, false):
      String(localized: "Can control and unlock", comment: "Settings › Devices: what a device may do")
    case (true, true, true):
      String(localized: "Can control and unlock, with sound", comment: "Settings › Devices: what a device may do")
    }
  }

  static let hasToAsk = String(
    localized: "Has to ask before opening this Mac",
    comment: "Settings › Devices: under the name of a Mac this one opens, which isn't allowed to open this one"
  )

  static func opensToo(_ address: String) -> String {
    String(
      localized: "This Mac opens it too, at \(address)",
      comment: """
        Settings › Devices: in the menu of a Mac allowed to open this one, which this one opens as well; its address
        """
    )
  }

  static func opens(_ address: String) -> String {
    String(
      localized: "This Mac opens it, at \(address)",
      comment: """
        Settings › Devices: in the menu of a Mac this one opens, which isn't allowed to open this one; its address
        """
    )
  }

  static let notOpened = String(
    localized: "Not opened from this Mac",
    comment: "Settings › Devices: in the menu of a Mac allowed to open this one, which this one doesn't open"
  )

  /// What Sound and Unlock in a device's menu give it, under the devices.
  ///
  /// - Parameter unlock: Whether some device has Unlock.
  /// - Returns: The note.
  static func menuNote(unlock: Bool) -> String {
    unlock
      ? String(
        localized: """
          Turn on Sound or Unlock in a device's More menu (⋯). Sound lets it hear everything this Mac plays. Unlock, for \
          a device that can control, lets it type this Mac's password at the lock screen. Echo never keeps the password.
          """,
        comment: "Settings › Devices: under the list, what the ticks Sound and Unlock in a device's menu give it"
      )
      : String(
        localized: "Turn on Sound in a device's More menu (⋯) to let it hear everything this Mac plays.",
        comment: "Settings › Devices: under the list, what the tick Sound in a device's menu gives it"
      )
  }

  static let dontLetOpen = String(
    localized: "Don't Let It Open This Mac…",
    comment: "Settings › Devices: in a device's menu, which asks first; messages on that device name it too"
  )

  static func dontLetOpenQuestion(_ name: String) -> String {
    String(
      localized: "Don't let \(name) open this Mac?",
      comment: "Settings › Devices: asked after Don't Let It Open This Mac…"
    )
  }

  static let dontLetOpenDetail = String(
    localized: "It has to ask again, and be allowed here, before it opens this Mac.",
    comment: "Settings › Devices: under Don't let it open this Mac?, what follows"
  )
  static let dontLetIt = String(
    localized: "Don't Let It",
    comment: "Settings › Devices: the answer to Don't let it open this Mac?"
  )
  static let stopOpening = String(
    localized: "Stop Opening It from Here…",
    comment: "Settings › Devices: in the menu of a Mac this one opens, which asks first"
  )

  static func stopOpeningQuestion(_ name: String) -> String {
    String(
      localized: "Stop opening \(name) from here?",
      comment: "Settings › Devices: asked after Stop Opening It from Here…"
    )
  }

  static func stopOpeningDetail(_ name: String) -> String {
    String(
      localized: """
        \(name) may still let this Mac open it. To end that too, go to Settings › Devices on \(name) and choose \
        \(MacWords.dontLetOpen).
        """,
      comment: """
        Settings › Devices, a Mac's page and its row's menu: before this Mac stops opening the Mac named, what doesn't \
        end with it; the last name is that of the item Don't Let It Open This Mac there
        """
    )
  }

  static let stopOpeningIt = String(
    localized: "Stop Opening It",
    comment: "Settings › Devices: the answer to Stop opening it from here?"
  )
  static let sound = String(
    localized: "Sound",
    comment: "Settings › Devices: in a device's menu, ticked while it may hear what this Mac plays, and on its chip"
  )
  static let unlock = String(
    localized: "Unlock",
    comment: """
      Settings › Devices: in a device's menu, ticked while it may unlock this Mac from its lock screen, and on its chip
      """
  )
  static let reopening = String(localized: "Reopening…", comment: "Settings: Echo is opening again")
  static let needsApplications = String(
    localized: "Quit Echo and move it to Applications for this.",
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
    comment: "Settings, under the share switch, the introduction and the pairing sheet: one line, Try Again beside it"
  )
  static let tryAgain = String(
    localized: "Try Again",
    comment: "Settings, the introduction and the pairing sheet: starts sharing again"
  )

  static func more(_ name: String) -> String {
    String(
      localized: "More for \(name)",
      comment: "Settings › Devices: what VoiceOver calls a device's menu, with Sound, Unlock and what ends its pairing"
    )
  }

  static let showStats = String(localized: "Show stats", comment: "Settings switch")
  static let showStatsDetail = String(
    localized: "Delay, frames, size and data over the picture.",
    comment: "Settings: under Show stats"
  )

  static func saveEnergyDetail(frames: Int) -> String {
    String(
      localized: "Up to \(frames) frames a second in Low Power Mode or Low Data Mode.",
      comment: "Settings: under Save Energy; the number is the most frames a second"
    )
  }

  static let stepsTitle = String(
    localized: "How to Turn One On",
    comment: "Settings › Permissions: over the steps that turn a permission on"
  )
  static let stepAllow = String(
    localized: "Click Allow… on its card",
    comment: "Settings › Permissions: the first step; Allow… is the button on a permission's card above"
  )
  static let stepsNote = String(
    localized: "Echo shows each step beside System Settings as you go.",
    comment: "Settings › Permissions: under the steps"
  )
  static let energy = String(localized: "Energy", comment: "Settings › Picture: over Save Energy")
  static let saveEnergyNote = String(
    localized: "If this Mac gets warm, Echo slows the picture even with Save Energy off.",
    comment: "Settings › Picture: under Save Energy"
  )

  static func version(_ number: String) -> String {
    String(localized: "Echo \(number)", comment: "Settings › General: the app's name and version")
  }

  static let noServers = String(
    localized: "No account and no servers.",
    comment: "Settings › General: under Echo's version"
  )
  static let checkNow = String(localized: "Check Now", comment: "Settings › General: checks for an update of Echo")
  static let checksForUpdates = String(
    localized: "Check for updates automatically",
    comment: "Settings › General: a switch"
  )
  static let updatesNote = String(
    localized: """
      When this is on, Echo checks once a day, as its main window opens. An update you downloaded installs by itself \
      while this Mac is shared and not in use.
      """,
    comment: "Settings › General: under Check for updates automatically"
  )
  static let shortcut = String(localized: "Shortcut", comment: "Settings › Keyboard: over the control shortcut")
  static let whileYouControl = String(
    localized: "While You Control",
    comment: "Settings › Keyboard: over what the keys do while controlling another Mac"
  )
  static let systemShortcuts = String(localized: "Send system shortcuts", comment: "Settings switch")
  static let systemShortcutsDetail = String(
    localized: "⌘Space, ⌘Tab and Mission Control go to the other Mac.",
    comment: "Settings: under Send system shortcuts"
  )
  static let zoomToTypeDetail = String(
    localized: "Typing zooms in where the other Mac's text is too small to read.",
    comment: "Settings: under Zoom to Type"
  )
  /// The shortcuts that go to the other Mac, as keys: ⌘ Space, ⌘ Tab, and ⌃ ↑, which opens Mission Control.
  static let systemShortcutKeys = [["⌘", KeyRowKeyWords.space], ["⌘", KeyRowKeyWords.tab], ["⌃", "↑"]]
  static let zoomSample = String(
    localized: "Hello",
    comment: "Settings › Keyboard: a word as if typed, drawn large over Zoom to Type"
  )
  static let change = String(
    localized: "Change…",
    comment: "Settings › Keyboard: beside the control shortcut, records another"
  )

  static func shortcutsOff(_ permission: String) -> String {
    String(
      localized: "This needs \(permission) on this Mac.",
      comment: "Settings › Keyboard: under Send system shortcuts, with Accessibility's name in System Settings"
    )
  }
}
