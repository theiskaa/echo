import Foundation

/// The names of the switches and rows that more than one place shows or that sentences quote: Settings on the Mac and
/// on iOS, the Mac's panel, the saving card and the steps iOS gives for the Mac. Each is written once, so a sentence
/// never quotes a name that changed.
package enum SettingLabelWords {
  package static let saveEnergy = String(
    localized: "Save Energy",
    comment: """
      Settings › Picture, and the card the saving mark opens: the switch that lets Echo save while Low Power Mode or \
      Low Data Mode is on
      """
  )
  package static let zoomToType = String(
    localized: "Zoom to Type",
    comment: "Settings › Keyboard: the switch that shows the Mac's text at 100% around where the person types"
  )
  package static let shareThisMac = String(
    localized: "Share this Mac",
    comment: "The Mac's panel and Settings › Sharing: the sharing switch, also quoted in sentences on iOS"
  )
  package static let pairIPhoneOrIPad = String(
    localized: "Pair iPhone or iPad",
    comment: "The Mac's pairing sheet and Settings › Sharing's row: its title, also quoted in sentences on iOS"
  )
}
