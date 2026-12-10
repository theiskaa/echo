import EchoFront
import Foundation

/// The words of the iPad's Settings.
enum MobileSettingsWords {
  static let title = String(localized: "Settings", comment: "iPad Settings: the title")
  static let done = String(localized: "Done", comment: "iPad Settings: closes it")
  static let thisIPad = String(localized: "This iPad", comment: "iPad Settings: the group over this iPad's name")
  static let name = String(localized: "Name", comment: "iPad Settings: this iPad's name, as the Macs see it")
  static let macs = String(localized: "Macs", comment: "iPad Settings: the group of the Macs this iPad opens")
  static let none = String(
    localized: "None yet. A Mac you pair with is listed here.",
    comment: "iPad Settings: in place of the Macs, before any is paired"
  )
  static let remaps = String(
    localized: "Use ⌥Tab and ⌥Space for ⌘Tab and ⌘Space on your Mac",
    comment: "iPad Settings: the switch that sends ⌥Tab and ⌥Space to the Mac as ⌘Tab and ⌘Space"
  )
  static let forget = String(localized: "Forget", comment: "iPad Settings: forgets a Mac, on its row and as asked")
  static let keys = String(localized: "Keys", comment: "iPad Settings: the group over the keys row's choices")
  static let showKeys = String(localized: "Show Keys", comment: "iPad Settings: when the keys row shows, a menu")
  static let automatically = String(
    localized: "Automatically",
    comment: "iPad Settings: Show Keys' choice that shows the keys row when the screen is touched"
  )
  static let always = String(
    localized: "Always",
    comment: "iPad Settings: Show Keys' choice that shows the keys row whenever the person controls the Mac"
  )
  static let haptics = String(localized: "Haptics", comment: "iPad Settings: the switch for the keys row's haptics")
  static let hapticsDetail = String(
    localized: "A light tap as you press a key",
    comment: "iPad Settings: under the switch for the keys row's haptics"
  )
  static let keysFootnote = String(
    localized: """
      Automatically shows esc, tab, ⌃ ⌥ ⌘ ⇧ and the arrows when you touch the screen or type on it, and hides them \
      when you use a keyboard or trackpad. Tap ⌃ ⌥ ⌘ or ⇧ for the next key, twice to lock it.
      """,
    comment: "iPad Settings: under the keys row's choices"
  )
  static let keyRepeat = String(localized: "Key Repeat", comment: "iPad Settings: the group over how held keys repeat")
  static let repeatDelay = String(
    localized: "Delay Until Repeat",
    comment: "iPad Settings: the slider for how long a key is held before it repeats"
  )
  static let long = String(localized: "Long", comment: "iPad Settings: the long end of Delay Until Repeat")
  static let short = String(localized: "Short", comment: "iPad Settings: the short end of Delay Until Repeat")
  static let repeatRate = String(
    localized: "Key Repeat Rate",
    comment: "iPad Settings: the slider for how fast a held key repeats"
  )
  static let slow = String(localized: "Slow", comment: "iPad Settings: the slow end of Key Repeat Rate")
  static let fast = String(localized: "Fast", comment: "iPad Settings: the fast end of Key Repeat Rate")
  static let hardwareKeyboard = String(
    localized: "Hardware Keyboard",
    comment: "iPad Settings: the group over the control shortcut and the keyboard's switches"
  )
  static let periodEscapes = String(
    localized: "Use ⌘. as Esc",
    comment: "iPad Settings: the switch that sends ⌘. to the Mac as the Esc key"
  )

  static func repeatFootnote(here: Here) -> String {
    switch here {
    case .mac:
      String(
        localized: """
          For keys you hold on the keys row and on a keyboard. macOS doesn't share its own Key Repeat setting.
          """,
        comment: "Settings: under the Key Repeat sliders"
      )
    case .iPad:
      String(
        localized: """
          For keys you hold on the keys row and on a keyboard. iPadOS doesn't share its own Key Repeat setting.
          """,
        comment: "iPad Settings: under the Key Repeat sliders"
      )
    }
  }

  static func hardwareFootnote(here: Here) -> String {
    switch here {
    case .mac:
      String(
        localized: """
          macOS keeps ⌘Tab and ⌘Space for itself. With ⌘. as Esc, a keyboard with no Esc key can still send it, as in \
          macOS.
          """,
        comment: "Settings: under the hardware keyboard's switches"
      )
    case .iPad:
      String(
        localized: """
          iPadOS keeps ⌘Tab and ⌘Space for itself. With ⌘. as Esc, a keyboard with no Esc key can still send it, as \
          in iPadOS.
          """,
        comment: "iPad Settings: under the hardware keyboard's switches"
      )
    }
  }

  static func repeatDelayValue(_ delay: Duration) -> String {
    delay.formatted(.units(allowed: [.seconds], width: .wide, fractionalPart: .show(length: 1)))
  }

  static func repeatRateValue(perSecond: Int) -> String {
    String(localized: "\(perSecond) a second", comment: "iPad Settings, VoiceOver: how many times a held key repeats")
  }

  static func forgetQuestion(_ name: String) -> String {
    String(localized: "Forget \(name)?", comment: "iPad Settings: asked before forgetting a Mac; the name is the Mac's")
  }

  static func forgetDetail(_ name: String) -> String {
    String(
      localized: "To open it again, pair again while you're near it. On \(name), forget this iPad too.",
      comment: "iPad Settings: under the question before forgetting a Mac; the name is the Mac's"
    )
  }
}
