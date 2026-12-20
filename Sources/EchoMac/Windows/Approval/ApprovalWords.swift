import EchoWire
import Foundation

/// The prompt's words.
enum ApprovalWords {
  static let message = String(
    localized: "Allow it only if you are expecting it.",
    comment: "Approval prompt: a Mac is asking to use this one"
  )
  static let control = String(localized: "Let it control this Mac", comment: "Approval prompt: checkbox")
  static let unlock = String(
    localized: "Let it unlock this Mac",
    comment: "Approval prompt: checkbox, off unless chosen, for a device remembered that may control this Mac"
  )
  static let unlockDetail = String(
    localized: "It can type this Mac's password at the lock screen. Echo never keeps it.",
    comment: "Approval prompt and the pairing sheet: under Let it unlock this Mac"
  )
  static let deny = String(localized: "Don't Allow", comment: "Approval prompt: button")
  static let allow = String(localized: "Allow", comment: "Approval prompt: button")
  static let noAnswerInTime = String(
    localized: "No answer in time",
    comment: "Approval prompt, held a moment after nobody answered: title"
  )

  static func title(_ name: String) -> String {
    String(localized: "\(name) wants to use this Mac", comment: "Approval prompt: title")
  }

  static func remember(_ name: String, device: ViewerKind) -> String {
    switch device {
    case .iPad:
      String(localized: "Remember this iPad", comment: "Approval prompt: checkbox, when an iPad asks")
    case .iPhone:
      String(localized: "Remember this iPhone", comment: "Approval prompt: checkbox, when an iPhone asks")
    case .mac:
      String(localized: "Remember \(name)", comment: "Approval prompt: checkbox, when a Mac asks; the name is its own")
    }
  }

  static func codeLabel(_ name: String) -> String {
    String(localized: "Check that \(name) shows the same code", comment: "Approval prompt: above the code")
  }

  static func wasntLetIn(_ name: String) -> String {
    String(
      localized: "\(name) wasn't let in. It can ask again.",
      comment: "Approval prompt, held a moment after nobody answered: what happened to the Mac that asked"
    )
  }

  static func confirm(_ name: String) -> String {
    String(
      localized: "allow “\(name)” to use this Mac",
      comment: "macOS's Touch ID or password dialog, after 'Echo is trying to': Allow was pressed other than by a click"
    )
  }

  static func confirmHearing(_ name: String) -> String {
    String(
      localized: "let “\(name)” hear this Mac",
      comment:
        "macOS's Touch ID or password dialog, after 'Echo is trying to': Allow on sound was pressed other than by a click"
    )
  }

  static func confirmUnlocking(_ name: String) -> String {
    String(
      localized: "let “\(name)” unlock this Mac",
      comment:
        "macOS's Touch ID or password dialog, after 'Echo is trying to': Unlock was turned on other than by a click"
    )
  }

  static func confirmWithUnlock(_ name: String) -> String {
    String(
      localized: "allow “\(name)” to use and unlock this Mac",
      comment:
        "macOS's Touch ID or password dialog, after 'Echo is trying to': Allow, with Unlock chosen, not all by a click"
    )
  }

  static func countdown(_ time: String) -> String {
    String(localized: "Closes in \(time) if you don't answer.", comment: "Approval prompt: time left, as 0:52")
  }
}
