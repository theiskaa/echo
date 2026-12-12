import EchoFront
import Foundation

/// The words of Settings on iOS.
enum MobileSettingsWords {
  /// The digits a delay's seconds show after the point, at most: 0.375s is a step.
  private static let delayDigits = 0...3
  /// The digits a rate shows after the point, at most: 5.5 a second is a step.
  private static let rateDigits = 0...1
  static let title = String(localized: "Settings", comment: "Settings: the title of its first page")
  static let close = String(localized: "Close", comment: "Settings: what VoiceOver reads for the button that closes it")
  static let name = String(localized: "Name", comment: "Settings › General: this device's name, as the Macs see it")
  static let nameFootnote = String(
    localized: "Your Macs see this name.",
    comment: "Settings › General: under the field for this device's name"
  )
  static let pairedMacs = String(
    localized: "Paired Macs",
    comment: "Settings › Macs: the group of the Macs this device has paired with"
  )
  static let none = String(
    localized: "None yet. A Mac you pair with is listed here.",
    comment: "Settings › Macs: in place of the Macs, before any is paired"
  )
  static let address = String(
    localized: "Address",
    comment: "Settings › Macs, a Mac's page: before the name or address the Mac is reached at"
  )
  static let forgetMac = String(
    localized: "Forget This Mac",
    comment: "Settings › Macs, a Mac's page: forgets the Mac, after asking"
  )
  static let remaps = String(
    localized: "Use ⌥Tab and ⌥Space for ⌘Tab and ⌘Space on your Mac",
    comment: "Settings › Keyboard: the switch that sends ⌥Tab and ⌥Space to the Mac as ⌘Tab and ⌘Space"
  )
  static let keys = String(localized: "Keys", comment: "Settings › Keyboard: the group over the keys row's choices")
  static let showKeys = String(localized: "Show Keys", comment: "Settings › Keyboard: when the keys row shows, a menu")
  static let automatically = String(
    localized: "Automatically",
    comment: "Settings › Keyboard: Show Keys' choice that shows the keys row when the screen is touched"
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
  static let keysFootnote = String(
    localized: """
      Automatically shows esc, tab, ⌃ ⌥ ⌘ ⇧ and the arrows when you touch the screen or type on it, and hides them \
      when you use a keyboard or trackpad. Tap ⌃ ⌥ ⌘ or ⇧ for the next key, twice to lock it.
      """,
    comment: "Settings › Keyboard: under the keys row's choices"
  )
  static let keyboardFromView = String(
    localized: "Bring the keyboard up or put it away from View in the bar.",
    comment: "Settings › Keyboard: after the keys row's footnote, with Never chosen on a device with no menu bar"
  )
  static let keyRepeat = String(
    localized: "Key Repeat",
    comment: "Settings › Keyboard: the group over how held keys repeat"
  )
  static let repeatDelay = String(
    localized: "Delay Until Repeat",
    comment: "Settings › Keyboard: the stepper for how long a key is held before it repeats"
  )
  static let repeatRate = String(
    localized: "Key Repeat Rate",
    comment: "Settings › Keyboard: the stepper for how fast a held key repeats"
  )
  static let hardwareKeyboard = String(
    localized: "Hardware Keyboard",
    comment: "Settings › Keyboard: the group over the control shortcut and the keyboard's switches"
  )
  static let periodEscapes = String(
    localized: "Use ⌘. as Esc",
    comment: "Settings › Keyboard: the switch that sends ⌘. to the Mac as the Esc key"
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

  /// Under the hardware keyboard's switches, with a key chosen for Trackpad Swipes: what it does.
  ///
  /// - Parameter key: The key's symbol, ⌃ or ⌥.
  /// - Returns: The line.
  static func swipeLine(_ key: String) -> String {
    String(
      localized: """
        Hold \(key) and swipe two fingers on a trackpad for Mission Control, the app's windows and your desktops, as \
        three fingers do on a Mac. A Magic Mouse's scroll with \(key) held swipes too, as the two can't be told apart.
        """,
      comment: "Settings › Keyboard: under the hardware keyboard's switches, what Trackpad Swipes does; the key held"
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
    localized: "Touch: tap what you want to click.",
    comment: "Settings › Touch: under Pointing's choices, what Touch does"
  )
  static let pointingTrackpadLine = String(
    localized: "Trackpad: slide to move a pointer, tap to click.",
    comment: "Settings › Touch: under Pointing's choices, what Trackpad does"
  )
  static let pointingForOneMac = String(
    localized: "Use Trackpad or Use Touch in the View menu sets it for one Mac.",
    comment: "Settings › Touch: under Pointing's choices, where the way to point is set for the Mac being controlled"
  )

  /// What Automatically picks on this device, from the size of its window: Trackpad on a phone, Touch on an iPad.
  static func pointingAutomaticallyLine(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "Automatically: Touch on this iPad.",
        comment: "Settings › Touch: under Pointing's choices, what Automatically picks on this iPad"
      )
    case .iPhone:
      String(
        localized: "Automatically: Trackpad on this iPhone.",
        comment: "Settings › Touch on an iPhone: under Pointing's choices, what Automatically picks on this iPhone"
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
  static let trackingSpeed = String(
    localized: "Tracking Speed",
    comment: "Settings › Touch: the group over the slider for how fast Trackpad mode's pointer goes"
  )

  /// Tracking Speed's step as VoiceOver reads it: "3 of 5".
  static func trackingStep(_ step: Int, of steps: Int) -> String {
    String(
      localized: "\(step) of \(steps)",
      comment: "Settings › Touch: Tracking Speed's step as VoiceOver reads it, counted from the slowest"
    )
  }
  static let gestures = String(
    localized: "Gestures",
    comment: "Settings › Touch: the row that opens the gestures on the Mac's picture"
  )
  static let saveEnergy = String(
    localized: "Save Energy",
    comment: "Settings › Picture: the switch that lets Echo save while Low Power Mode or Low Data Mode is on"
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
  static let aboutNote = String(
    localized: "Your Mac's screen comes straight to you.\nEcho has no account and no servers.",
    comment: "Settings › About: under the app's version"
  )

  static func thisDevice(_ here: Here) -> String {
    switch here {
    case .mac, .iPad: String(localized: "This iPad", comment: "Settings › General: the group over this device's name")
    case .iPhone:
      String(localized: "This iPhone", comment: "Settings › General on an iPhone: the group over this device's name")
    }
  }

  static func repeatFootnote(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized:
          "For keys you hold on the keys row and on a keyboard. iPadOS doesn't share its own Key Repeat setting.",
        comment: "Settings › Keyboard: under the Key Repeat steppers"
      )
    case .iPhone:
      String(
        localized: "For keys you hold on the keys row and on a keyboard. iOS doesn't share its own Key Repeat setting.",
        comment: "Settings › Keyboard on an iPhone: under the Key Repeat steppers"
      )
    }
  }

  static func hardwareFootnote(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: """
          iPadOS keeps ⌘Tab and ⌘Space for itself. With ⌘. as Esc, a keyboard with no Esc key can still send it, as \
          in iPadOS.
          """,
        comment: "Settings › Keyboard: under the hardware keyboard's switches"
      )
    case .iPhone:
      String(
        localized: """
          iOS keeps ⌘Tab and ⌘Space for itself. With ⌘. as Esc, a keyboard with no Esc key can still send it, as in \
          iOS.
          """,
        comment: "Settings › Keyboard on an iPhone: under the hardware keyboard's switches"
      )
    }
  }

  /// What Save Energy does: the most frames a second the modes ask the Mac for, and, only on a device whose screen
  /// sleeps sooner in Low Power Mode, that it does.
  static func saveEnergyNote(frames: Int, sleepsSooner: Bool, here: Here) -> String {
    switch (sleepsSooner, here) {
    case (true, .mac), (true, .iPad):
      String(
        localized: """
          In Low Power Mode or Low Data Mode, the Mac's picture shows up to \(frames) frames a second, and in Low \
          Power Mode this iPad's screen sleeps sooner. A warm iPad slows the picture either way.
          """,
        comment: "Settings › Picture: under Save Energy, on a device whose screen sleeps sooner in Low Power Mode"
      )
    case (false, .mac), (false, .iPad):
      String(
        localized: """
          In Low Power Mode or Low Data Mode, the Mac's picture shows up to \(frames) frames a second. A warm iPad \
          slows the picture either way.
          """,
        comment: "Settings › Picture: under Save Energy"
      )
    case (true, .iPhone):
      String(
        localized: """
          In Low Power Mode or Low Data Mode, the Mac's picture shows up to \(frames) frames a second, and in Low \
          Power Mode this iPhone's screen sleeps sooner. A warm iPhone slows the picture either way.
          """,
        comment: "Settings › Picture on an iPhone: under Save Energy, as its screen sleeps sooner in Low Power Mode"
      )
    case (false, .iPhone):
      String(
        localized: """
          In Low Power Mode or Low Data Mode, the Mac's picture shows up to \(frames) frames a second. A warm iPhone \
          slows the picture either way.
          """,
        comment: "Settings › Picture on an iPhone: under Save Energy"
      )
    }
  }

  /// A delay as its stepper shows it, short: "0.5s".
  ///
  /// - Parameters:
  ///   - delay: The delay.
  ///   - locale: The region whose numbers and units it is written in.
  /// - Returns: The delay in seconds.
  static func repeatDelayValue(_ delay: Duration, locale: Locale) -> String {
    seconds(delay, width: .narrow, locale: locale)
  }

  /// A delay as VoiceOver reads it, in words: "0.5 seconds".
  ///
  /// - Parameters:
  ///   - delay: The delay.
  ///   - locale: The region whose numbers and units it is written in.
  /// - Returns: The delay in seconds.
  static func repeatDelaySpoken(_ delay: Duration, locale: Locale) -> String {
    seconds(delay, width: .wide, locale: locale)
  }

  /// How many times a held key repeats a second, as its stepper shows it and VoiceOver reads it: "5.5 a second".
  ///
  /// - Parameters:
  ///   - perSecond: The repeats a second.
  ///   - locale: The region whose numbers it is written in.
  /// - Returns: The rate.
  static func repeatRateValue(perSecond: Double, locale: Locale) -> String {
    let digits = FloatingPointFormatStyle<Double>(locale: locale)
      .precision(.fractionLength(rateDigits))
    let rate = perSecond.formatted(digits)
    return String(
      localized: "\(rate) a second",
      locale: locale,
      comment: "Settings › Keyboard: how many times a held key repeats a second, beside its stepper"
    )
  }

  private static func seconds(
    _ delay: Duration,
    width: Measurement<UnitDuration>.FormatStyle.UnitWidth,
    locale: Locale
  ) -> String {
    let digits = FloatingPointFormatStyle<Double>(locale: locale)
      .precision(.fractionLength(delayDigits))
    let style = Measurement<UnitDuration>.FormatStyle(
      width: width,
      locale: locale,
      usage: .asProvided,
      numberFormatStyle: digits
    )
    return Measurement(value: delay / .seconds(1), unit: UnitDuration.seconds)
      .formatted(style)
  }

  static func forgetDetail(_ name: String, here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "To open it again, pair again while you're near it. On \(name), forget this iPad too.",
        comment: "Settings › Macs: under the question before forgetting a Mac; the name is the Mac's"
      )
    case .iPhone:
      String(
        localized: "To open it again, pair again while you're near it. On \(name), forget this iPhone too.",
        comment: "Settings › Macs on an iPhone: under the question before forgetting a Mac; the name is the Mac's"
      )
    }
  }
}
