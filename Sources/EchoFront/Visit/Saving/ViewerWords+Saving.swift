import EchoWire
import Foundation

/// The viewer's words for what a device saves while it shows a Mac: the mark beside the visit's state, its card, the
/// note at the picture's foot and the stats card's line. `name` is the other Mac's name. Only a device that saves shows
/// them, so each sentence that names the device names that one: a Mac saves nothing.
extension ViewerWords {
  static let savingLabel = String(
    localized: "Saving energy",
    comment: "Viewer: what VoiceOver calls the mark beside the visit's state while this device saves"
  )
  static let savingHint = String(
    localized: "Shows what Echo saves, and turns it off.",
    comment: "Viewer: VoiceOver's hint for the mark beside the visit's state while this device saves"
  )
  static let saving = String(localized: "Saving", comment: "Stats: why this device saves, or nothing")
  static let saveEnergy = String(
    localized: "Save Energy",
    comment: "Viewer: the switch on the card the saving mark opens, named as in Settings › Picture"
  )
  static let saveEnergyAlso = String(
    localized: "Also in Settings, under Picture.",
    comment: "Viewer: under Save Energy on the card the saving mark opens"
  )
  static let savingClose = String(
    localized: "Close",
    comment: "Viewer: what Esc on a keyboard presses on the card the saving mark opens, which closes it; never shown"
  )

  /// Why the device saves: the card's title, the mark's value for VoiceOver, and the stats card's Saving line.
  static func savingReason(_ reason: SavingReason, here: Here) -> String {
    switch (reason, here) {
    case (.lowPowerMode, _):
      String(localized: "Low Power Mode is on", comment: "Viewer: why this device saves; the mode is iOS's own name")
    case (.lowDataMode, _):
      String(localized: "Low Data Mode is on", comment: "Viewer: why this device saves; the mode is iOS's own name")
    case (.warm, .mac), (.warm, .iPad):
      String(localized: "This iPad is warm", comment: "Viewer: why this device saves, when the system says it is warm")
    case (.hot, .mac), (.hot, .iPad):
      String(localized: "This iPad is hot", comment: "Viewer: why this device saves, when the system says it is hot")
    case (.warm, .iPhone):
      String(
        localized: "This iPhone is warm",
        comment: "Viewer on an iPhone: why this device saves, when the system says it is warm"
      )
    case (.hot, .iPhone):
      String(
        localized: "This iPhone is hot",
        comment: "Viewer on an iPhone: why this device saves, when the system says it is hot"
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
    switch here {
    case .mac, .iPad:
      String(
        localized: "This iPad's screen may sleep sooner while \(name)'s screen is still.",
        comment: "Viewer: on the saving card, when this device's screen sleeps sooner; the name is the Mac's"
      )
    case .iPhone:
      String(
        localized: "This iPhone's screen may sleep sooner while \(name)'s screen is still.",
        comment: "Viewer on an iPhone: on the saving card, when its screen sleeps sooner; the name is the Mac's"
      )
    }
  }

  static func savingHeatFootnote(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "A warm iPad slows the picture even with Save Energy off, to protect it.",
        comment: "Viewer: under Save Energy on the saving card, while this device is warm or hot"
      )
    case .iPhone:
      String(
        localized: "A warm iPhone slows the picture even with Save Energy off, to protect it.",
        comment: "Viewer on an iPhone: under Save Energy on the saving card, while it is warm or hot"
      )
    }
  }

  /// The note at the picture's foot while the picture is slower for the device's sake.
  static func savingNote(_ note: SavingShown.Note, name: String, here: Here) -> String {
    switch (note, here) {
    case (.hot, .mac), (.hot, .iPad):
      String(
        localized: "This iPad is hot. \(name)'s picture is slower until it cools.",
        comment: "Viewer: the note at the picture's foot while this device is hot; the name is the Mac's"
      )
    case (.hot, .iPhone):
      String(
        localized: "This iPhone is hot. \(name)'s picture is slower until it cools.",
        comment: "Viewer on an iPhone: the note at the picture's foot while it is hot; the name is the Mac's"
      )
    case (.warm, .mac), (.warm, .iPad):
      String(
        localized: "This iPad is warm. \(name)'s picture is slower until it cools.",
        comment: "Viewer: the note at the picture's foot while this device is warm and Save Energy is off"
      )
    case (.warm, .iPhone):
      String(
        localized: "This iPhone is warm. \(name)'s picture is slower until it cools.",
        comment: "Viewer on an iPhone: the note at the picture's foot while it is warm and Save Energy is off"
      )
    }
  }
}
