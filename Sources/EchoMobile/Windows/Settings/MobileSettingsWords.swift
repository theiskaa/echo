import EchoFront
import Foundation

/// The words of Settings on iOS.
enum MobileSettingsWords {
  static let title = String(localized: "Settings", comment: "Settings: the title of its first page")
  static let close = String(localized: "Close", comment: "Settings: what VoiceOver reads for the button that closes it")
  static let pairedMacs = String(
    localized: "Paired Macs",
    comment: "Settings › Macs: the group of the Macs this device has paired with"
  )
  static let none = String(
    localized: "None yet. A Mac you pair with is listed here.",
    comment: "Settings › Macs: in place of the Macs, above Add a Mac, before any is paired"
  )
  static let forgetMac = String(
    localized: "Forget This Mac",
    comment: "A Mac's page, in Settings and from the home: forgets the Mac, after asking"
  )
  static let remaps = String(
    localized: "⌥Tab and ⌥Space",
    comment: "Settings › Keyboard: the switch that sends ⌥Tab and ⌥Space to the Mac as ⌘Tab and ⌘Space"
  )
  static let remapsDetail = String(
    localized: "Sent to your Mac as ⌘Tab and ⌘Space",
    comment: "Settings › Keyboard: under the switch for ⌥Tab and ⌥Space, what it does"
  )
  static let keys = String(localized: "Keys", comment: "Settings › Keyboard: the group over the keys row's choices")
  static let showKeys = String(localized: "Show Keys", comment: "Settings › Keyboard: when the keys row shows, a menu")
  static let whenITouch = String(
    localized: "When I touch",
    comment: """
      Settings › Keyboard: Show Keys' choice that shows the keys row when the screen is touched or typed on, and hides \
      it when a keyboard or trackpad is used
      """
  )
  static let always = String(
    localized: "Always",
    comment: "Settings › Keyboard: Show Keys' choice that shows the keys row whenever the person controls the Mac"
  )
  static let never = String(
    localized: "Never",
    comment: "Settings › Keyboard: Show Keys' choice that never shows the keys row"
  )
  static let haptics = String(
    localized: "Haptics",
    comment: "Settings › Keyboard: the switch for the keys row's haptics"
  )
  static let hapticsDetail = String(
    localized: "A light tap as you press a key",
    comment: "Settings › Keyboard: under the switch for the keys row's haptics"
  )
  static let zoomToTypeDetail = String(
    localized: "The picture follows where you type",
    comment: "Settings › Keyboard: under Zoom to Type, what it does"
  )
  static let lineTyping = String(
    localized: "Line Typing",
    comment: "Settings › Keyboard: the switch that shows Live and Line above the keyboard"
  )
  static let lineTypingDetail = String(
    localized: "Write a line, then send it",
    comment: "Settings › Keyboard: under Line Typing, what it does"
  )
  static let keysFootnote = String(
    localized: "Tap ⌃ ⌥ ⌘ or ⇧ for the next key, twice to lock it.",
    comment: "Settings › Keyboard: under the keys row's choices, how a modifier on the keys row is held"
  )
  static let keyboardFromView = String(
    localized: "Bring the keyboard up or put it away from View in the bar.",
    comment: "Settings › Keyboard: under the keys row's choices, with Never chosen on a device with no menu bar"
  )
  static let typing = String(
    localized: "Typing",
    comment: "Settings › Keyboard: the group over Zoom to Type and Line Typing"
  )
  static let hardwareKeyboard = String(
    localized: "With a keyboard attached",
    comment: "Settings › Keyboard: the group over what an attached keyboard does"
  )
  static let controlShortcut = String(
    localized: "Control Shortcut",
    comment: "Settings › Keyboard: the title of the page where the shortcut that takes or gives back control is changed"
  )
  static let periodEscapes = String(
    localized: "⌘. as Esc",
    comment: "Settings › Keyboard: the switch that sends ⌘. to the Mac as the Esc key"
  )
  static let periodEscapesDetail = String(
    localized: "For a keyboard with no Esc key",
    comment: "Settings › Keyboard: under the switch for ⌘. as Esc, what it is for"
  )
  static let swipeKey = String(
    localized: "Trackpad Swipes",
    comment: "Settings › Keyboard: the menu of the key that, held, makes a trackpad's two-finger swipe the Mac's"
  )
  static let swipeOff = String(
    localized: "Off",
    comment: "Settings › Keyboard: Trackpad Swipes' choice that leaves every two-finger scroll a scroll"
  )

  /// Trackpad Swipes' choice of a key.
  ///
  /// - Parameter key: The key's symbol, ⌃ or ⌥.
  /// - Returns: The choice's words.
  static func swipeWith(_ key: String) -> String {
    String(
      localized: "With \(key)",
      comment: "Settings › Keyboard: Trackpad Swipes' choice of the key held to swipe; the key's symbol, ⌃ or ⌥"
    )
  }

  /// Under an attached keyboard's rows, with a key chosen for Trackpad Swipes: what it does.
  ///
  /// - Parameter key: The key's symbol, ⌃ or ⌥.
  /// - Returns: The line.
  static func swipeLine(_ key: String) -> String {
    String(
      localized: """
        Hold \(key) and swipe two fingers on a trackpad for Mission Control, the app's windows and your desktops, as \
        three fingers do on a Mac. A Magic Mouse's scroll with \(key) held swipes too, as the two can't be told apart.
        """,
      comment: "Settings › Keyboard: under an attached keyboard's rows, what Trackpad Swipes does; the key held"
    )
  }
  static let pointing = String(
    localized: "Pointing",
    comment: "Settings › Touch: the group over how fingers point on a Mac the person picked no way for"
  )
  static let pointingAutomatically = String(
    localized: "Automatically",
    comment: "Settings › Touch: Pointing's choice that leaves it to the size of the window"
  )
  static let pointingTouch = String(
    localized: "Touch",
    comment: "Settings › Touch: Pointing's choice where a tap clicks where it lands"
  )
  static let pointingTrackpad = String(
    localized: "Trackpad",
    comment: "Settings › Touch: Pointing's choice where one finger moves a pointer, as on a laptop's trackpad"
  )
  static let pointingTouchLine = String(
    localized: "Tap what you want to click.",
    comment: "Settings › Touch: under Pointing's choices while Touch is chosen, what it does"
  )
  static let pointingTrackpadLine = String(
    localized: "Slide to move the pointer, tap to click.",
    comment: "Settings › Touch: under Pointing's choices while Trackpad is chosen, what it does"
  )
  static let pointingForOneMac = String(
    localized: "A Mac can have its own way of pointing, on its page.",
    comment: "Settings › Touch: under Pointing's group, where the way to point is set for one Mac"
  )

  /// What Automatically picks on this device, from the shape of its window: Trackpad on a phone, and on an iPad
  /// Trackpad either way up, but Touch upright where the Mac's screen leaves no room for the trackpad under it.
  static func pointingAutomaticallyLine(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: """
          Uses Trackpad on this iPad, or Touch when it's upright and the Mac's screen leaves no room for the \
          trackpad.
          """,
        comment: """
          Settings › Touch: under Pointing's choices while Automatically is chosen, what it picks on this iPad: \
          Trackpad held either way, and Touch only upright when the Mac's screen is too tall for the trackpad under \
          its picture
          """
      )
    case .iPhone:
      String(
        localized: "Uses Trackpad on this iPhone.",
        comment: "Settings › Touch on an iPhone: under Pointing's choices while Automatically is chosen, what it picks"
      )
    }
  }
  static let pointingDefault = String(
    localized: "Default",
    comment: "Settings › Macs, a Mac's page: Pointing's choice that follows the way chosen in Settings › Touch"
  )
  static let macPointingFootnote = String(
    localized: "Default follows Settings › Touch.",
    comment: "Settings › Macs, a Mac's page: under Pointing's menu"
  )
  static let trackpadSettings = String(
    localized: "Trackpad",
    comment: "Settings › Touch: the group of Trackpad mode's own settings"
  )
  static let trackingSpeed = String(
    localized: "Speed",
    comment: "Settings › Touch, under Trackpad: the slider for how fast Trackpad mode's pointer goes"
  )
  static let help = String(
    localized: "Help",
    comment: "Settings › Touch: the group of Gestures and the trackpad's lesson"
  )

  /// Speed's step as VoiceOver reads it: "3 of 5".
  static func trackingStep(_ step: Int, of steps: Int) -> String {
    String(
      localized: "\(step) of \(steps)",
      comment: "Settings › Touch: Speed's step as VoiceOver reads it, counted from the slowest"
    )
  }
  static let leftHanded = String(
    localized: "Left Hand",
    comment: "Settings › Touch: the switch that puts the trackpad's right-click corner on its left"
  )
  static let leftHandedDetail = String(
    localized: "Right click moves to the left corner",
    comment: "Settings › Touch: under Left Hand, what it does"
  )
  static let dragging = String(
    localized: "Dragging",
    comment: "Settings › Touch: the menu of when a drag on the trackpad drops"
  )
  static let dragDropsAfterLift = String(
    localized: "Drops after you lift",
    comment: "Settings › Touch › Dragging: a drag drops a moment after the finger lifts"
  )
  static let dragDropsOnTap = String(
    localized: "Drops when you tap",
    comment: "Settings › Touch › Dragging: a drag holds after the finger lifts until a tap"
  )
  static let sentFiles = String(
    localized: "Files",
    comment: "Settings › Macs: the menu of where files sent or pasted from this device go on the Mac"
  )
  static let sentFilesPlace = String(
    localized: "Place where I'm working",
    comment: "Settings › Macs › Files: files go into the document or field in front on the Mac, as a paste does"
  )
  static let sentFilesSave = String(
    localized: "Save to Downloads/Echo",
    comment: "Settings › Macs › Files: files are saved in the Echo folder in the Mac's Downloads, and put nowhere"
  )
  static let sentFilesFootnote = String(
    localized: "Where files you send or paste to a Mac go. Files you drag onto its screen land where you drop them.",
    comment: "Settings › Macs: under Files; what it is for, and that files dragged onto the Mac's picture aren't"
  )
  static let gestures = String(
    localized: "Gestures",
    comment: "Settings › Touch: the row that opens the gestures on the Mac's picture"
  )
  static let saveEnergyAutomatically = String(
    localized: "Automatically",
    comment: "Settings › Picture: where Save Energy stands while it is on, as Echo then saves whenever a mode is on"
  )
  static let saveEnergyOff = String(
    localized: "Off",
    comment: "Settings › Picture: where Save Energy stands while it is off"
  )
  static let appName = String(localized: "Echo", comment: "Settings › About: the app's name")

  static let clearName = String(
    localized: "Clear",
    comment: "Settings: what VoiceOver reads for the button that empties the field of this device's name"
  )

  /// Under this device's name: who sees it, and what an empty field means.
  ///
  /// - Parameter own: The device's own name, "iPhone" or "iPad".
  /// - Returns: The line.
  static func nameFootnote(_ own: String) -> String {
    String(
      localized: "Your Macs see this name. Clear it to go back to \(own).",
      comment: "Settings: under the field of this device's name, with the device's own name, iPhone or iPad"
    )
  }

  /// What Save Energy does: the most frames a second the modes ask the Mac for, and, only on a device whose screen
  /// sleeps sooner in Low Power Mode, that it does.
  static func saveEnergyNote(frames: Int, sleepsSooner: Bool, here: Here) -> String {
    let device = here.inHand
    return if sleepsSooner {
      String(
        localized: """
          In Low Power Mode or Low Data Mode, the Mac's picture shows up to \(frames) frames a second, and in Low \
          Power Mode \(device.named)'s screen sleeps sooner. A warm \(device.kind) slows the picture either way.
          """,
        comment: """
          Settings › Picture: under Save Energy, on a device whose screen sleeps sooner in Low Power Mode; it is named \
          as "this iPad", then as "iPad"
          """
      )
    } else {
      String(
        localized: """
          In Low Power Mode or Low Data Mode, the Mac's picture shows up to \(frames) frames a second. A warm \
          \(device.kind) slows the picture either way.
          """,
        comment: "Settings › Picture: under Save Energy; the device is named as \"iPad\""
      )
    }
  }

  static func forgetDetail(_ name: String, here: Here) -> String {
    String(
      localized: "To open it again, pair again while you're near it. On \(name), forget \(here.inHand.named) too.",
      comment: """
        Settings › Macs: under the question before forgetting a Mac; the name is the Mac's, and the device is named as \
        "this iPad"
        """
    )
  }
}
