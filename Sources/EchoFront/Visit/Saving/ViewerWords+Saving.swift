import EchoWire
import Foundation

/// The viewer's words for what a device saves while it shows a Mac: the mark beside the visit's state, its card, the
/// note at the picture's foot and the stats card's line. `name` is the other Mac's name. Only a device that saves shows
/// them, and each sentence that names the device names the one that saves, a Mac as well as an iPad or an iPhone.
extension ViewerWords {
  static let savingLabel = String(
    localized: "Saving energy",
    comment: "Viewer: what VoiceOver calls the mark beside the visit's state while this device saves"
  )
  static let savingHint = String(
    localized: "Shows what Echo saves, and turns it off.",
    comment: "Viewer: VoiceOver's hint for the mark beside the visit's state while this device saves"
  )
  static let savingHeatHint = String(
    localized: "Shows how much slower the picture is.",
    comment: "Viewer: VoiceOver's hint for the mark beside the visit's state while this device is warm or hot"
  )
  static let saving = String(localized: "Saving", comment: "Stats: why this device saves, or nothing")
  static let saveEnergyAlso = String(
    localized: "Also in Settings.",
    comment: "Viewer: under Save Energy on the card the saving mark opens, which an iPhone and an iPad show"
  )
  static let savingClose = String(
    localized: "Close",
    comment: "Viewer: what Esc on a keyboard presses on the card the saving mark opens, which closes it; never shown"
  )

  /// Why the device saves: the card's title, the mark's value for VoiceOver, and the stats card's Saving line.
  static func savingReason(_ reason: SavingReason, here: Here) -> String {
    switch reason {
    case .lowPowerMode:
      String(localized: "Low Power Mode is on", comment: "Viewer: why this device saves; the mode is iOS's own name")
    case .lowDataMode:
      String(localized: "Low Data Mode is on", comment: "Viewer: why this device saves; the mode is iOS's own name")
    case .warm:
      String(
        localized: "\(here.namedFirst) is warm",
        comment: "Viewer: why this device saves, when the system says it is warm; it is named as \"This iPad\""
      )
    case .hot:
      String(
        localized: "\(here.namedFirst) is hot",
        comment: "Viewer: why this device saves, when the system says it is hot; it is named as \"This iPad\""
      )
    }
  }

  static func savingCap(_ name: String, cap: FrameCap) -> String {
    String(
      localized: "\(name)'s picture shows up to \(Int(cap.rawValue)) frames a second.",
      comment: "Viewer: on the saving card, the most new pictures a second the Mac is asked for; the name is the Mac's"
    )
  }

  static func savingScreen(_ name: String, here: Here) -> String {
    String(
      localized: "\(here.namedFirst)'s screen may sleep sooner while \(name)'s screen is\u{00A0}still.",
      comment: """
        Viewer: on the saving card, when this device's screen sleeps sooner; it is named as "This iPad", and the \
        second name is the Mac's
        """
    )
  }

  static func savingHeat(_ name: String, cap: FrameCap) -> String {
    String(
      localized: "\(name)'s picture shows up to \(Int(cap.rawValue)) frames a second until it cools.",
      comment: "Viewer: on the saving card, under \"This iPad is hot\", which \"it\" is; the name is the Mac's"
    )
  }

  /// The note at the picture's foot while the picture is slower for the device's sake.
  static func savingNote(_ note: SavingShown.Note, name: String, here: Here) -> String {
    switch note {
    case .hot:
      String(
        localized: "\(here.namedFirst) is hot. \(name)'s picture is slower until it cools.",
        comment: """
          Viewer: the note at the picture's foot while this device, named as "This iPad", is hot; the second name is \
          the Mac's
          """
      )
    case .warm:
      String(
        localized: "\(here.namedFirst) is warm. \(name)'s picture is slower until it cools.",
        comment: """
          Viewer: the note at the picture's foot while this device, named as "This iPad", is warm and Save Energy is \
          off; the second name is the Mac's
          """
      )
    }
  }
}
