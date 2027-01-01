import EchoWire
import Foundation

/// The words of the question whether a device may use this Mac, on the prompt and on the sheet whose code it scanned.
enum ApprovalWords {
  static let message = String(
    localized: "It wants to use this Mac with Echo. Allow it only if you are expecting it.",
    comment: "Approval prompt: under the title, which names the device asking"
  )
  static let control = String(localized: "Let it control this Mac", comment: "Approval prompt: switch")
  static let remember = String(
    localized: "Remember it",
    comment: "Approval prompt: switch; a device remembered opens this Mac again without asking"
  )
  static let hear = String(
    localized: "Let it hear this Mac",
    comment: "Approval prompt and the pairing sheet: switch, off unless chosen, for a device remembered"
  )
  static let hearDetail = String(
    localized: "It hears everything this Mac plays: other apps, alerts and calls too.",
    comment: "Approval prompt and the pairing sheet: under Let it hear this Mac, once on"
  )
  static let unlock = String(
    localized: "Let it unlock this Mac",
    comment: "Approval prompt and the pairing sheet: switch, off unless chosen, for a device that may control this Mac"
  )
  static let needsRemember = String(
    localized: "Remember it to let it hear or unlock this Mac.",
    comment: "Approval prompt: under the switches, while Remember it is off, so neither can be turned on"
  )
  static let needsRememberToHear = String(
    localized: "Remember it to let it hear this Mac.",
    comment: "Approval prompt: under the switches, while control and Remember it are off, so it could only hear"
  )
  static let unlockNeedsControl = String(
    localized: "Let it control this Mac to let it unlock it too.",
    comment: "Approval prompt: under the switches, while control is off, so Unlock can't be turned on"
  )
  static let unlockDetail = String(
    localized: "It can type your password at the lock screen. Echo never keeps it.",
    comment: "Approval prompt and the pairing sheet: under Let it unlock this Mac, once on"
  )
  static let changeLater = String(
    localized: "You can change these in Settings › Devices.",
    comment: "Approval prompt and the pairing sheet: under the switches of what it may do"
  )
  static let changeThisLater = String(
    localized: "You can change this in Settings › Devices.",
    comment: "Pairing sheet: under Let it hear this Mac alone, for a device that will only watch"
  )
  static let deny = String(localized: "Don’t Allow", comment: "Approval prompt and the pairing sheet: button")
  static let allow = String(localized: "Allow", comment: "Approval prompt and the pairing sheet: button")
  static let noAnswerInTime = String(
    localized: "No answer in time",
    comment: "Approval prompt, held a moment after nobody answered: title"
  )

  static func title(_ name: String) -> String {
    String(
      localized: "Allow \(name)?",
      comment: "Approval prompt and the pairing sheet: title; the name is whatever the device asking chose"
    )
  }

  static func scanned(_ device: ViewerKind) -> String {
    switch device {
    case .iPad:
      String(
        localized: "It scanned the code on this Mac. Allow it only if the iPad says Click Allow.",
        comment: "Pairing sheet, after an iPad's scan: under the title, which names the iPad"
      )
    case .iPhone:
      String(
        localized: "It scanned the code on this Mac. Allow it only if the iPhone says Click Allow.",
        comment: "Pairing sheet, after an iPhone's scan: under the title, which names the iPhone"
      )
    case .mac:
      String(
        localized: "It scanned the code on this Mac. Allow it only if the other device says Click Allow.",
        comment: "Pairing sheet, after a Mac took the code: under the title, which names that Mac"
      )
    }
  }

  static func codeLabel(_ name: String) -> String {
    String(localized: "Check that \(name) shows the same code", comment: "Approval prompt: above the code")
  }

  static func wasntLetIn(_ name: String) -> String {
    String(
      localized: "\(name) wasn’t let in. It can ask again.",
      comment: "Approval prompt, held a moment after nobody answered: what happened to the Mac that asked"
    )
  }

  static func confirm(_ name: String) -> String {
    String(
      localized: "allow “\(name)” to use this Mac",
      comment: "macOS's Touch ID or password dialog, after 'Echo is trying to': Allow was pressed other than by a click"
    )
  }

  static func confirmControlling(_ name: String) -> String {
    String(
      localized: "let “\(name)” control this Mac",
      comment:
        "macOS’s Touch ID or password dialog, after 'Echo is trying to': Control was turned on other than by a click"
    )
  }

  static func confirmHearing(_ name: String) -> String {
    String(
      localized: "let “\(name)” hear this Mac",
      comment:
        "macOS’s Touch ID or password dialog, after 'Echo is trying to': Allow on sound was pressed other than by a click"
    )
  }

  static func confirmUnlocking(_ name: String) -> String {
    String(
      localized: "let “\(name)” unlock this Mac",
      comment:
        "macOS’s Touch ID or password dialog, after 'Echo is trying to': Unlock was turned on other than by a click"
    )
  }

  static func confirmWithUnlock(_ name: String) -> String {
    String(
      localized: "allow “\(name)” to use and unlock this Mac",
      comment:
        "macOS’s Touch ID or password dialog, after 'Echo is trying to': Allow, with Unlock chosen, not all by a click"
    )
  }

  static func confirmWithHearing(_ name: String) -> String {
    String(
      localized: "allow “\(name)” to use and hear this Mac",
      comment:
        "macOS’s Touch ID or password dialog, after 'Echo is trying to': Allow, with Sound chosen, not all by a click"
    )
  }

  static func confirmWithAll(_ name: String) -> String {
    String(
      localized: "allow “\(name)” to use, hear and unlock this Mac",
      comment:
        "macOS’s Touch ID or password dialog, after 'Echo is trying to': Allow, with Sound and Unlock, not by a click"
    )
  }

  static func countdown(_ time: String) -> String {
    String(localized: "Closes in \(time)", comment: "Approval prompt and the pairing sheet: time left, as 0:52")
  }
}
