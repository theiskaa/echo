import Foundation

/// The names of the switches and rows that more than one place shows or that sentences quote: Settings on the Mac and
/// on iOS, the Mac's panel, the saving card and the steps iOS gives for the Mac. Each is written once, so a sentence
/// never quotes a name that changed. Start in Control's line is here too, as it says the same on both.
package enum SettingLabelWords {
  package static let saveEnergy = String(
    localized: "Save Energy",
    comment: """
      Settings, and the card the saving mark opens: the switch that lets Echo save while Low Power Mode or \
      Low Data Mode is on
      """
  )
  package static let zoomToType = String(
    localized: "Zoom to Type",
    comment: "Settings › Keyboard: the switch that shows the Mac's text at 100% around where the person types"
  )
  package static let startInControl = String(
    localized: "Start in Control",
    comment: "Settings: the switch that takes control of a Mac as it opens, where the Mac allows it"
  )
  package static let startInControlDetail = String(
    localized: "Take control as soon as a device opens, when it lets you.",
    comment: "Settings: under Start in Control, what it does; a Mac that only lets this device watch is watched"
  )
  package static let shareThisMac = String(
    localized: "Share this Mac",
    comment: "The Mac's panel, introduction and Settings › This Mac: the sharing switch, quoted where pairing needs it"
  )
  package static let pairIPhoneOrIPad = String(
    localized: "Pair iPhone or iPad",
    comment: "The Mac's pairing sheet and Settings' rows that open it: its title, also quoted in sentences on iOS"
  )
}
