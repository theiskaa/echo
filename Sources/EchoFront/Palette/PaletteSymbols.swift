import EchoModel

/// The system symbols of the command palette's rows that no other control shows.
package enum PaletteSymbols {
  /// The palette itself, on its button, its key and its menu item.
  package static let palette = KeyRowSymbols.palette
  static let sendFiles = "doc"
  static let sendPhotos = "photo"
  static let bring = "square.and.arrow.down"
  static let take = "cursorarrow"
  static let giveBack = "eye"
  static let display = "display"
  static let lastWindow = KeyRowSymbols.lastWindow
  static let fit = "arrow.down.right.and.arrow.up.left"
  static let actualSize = "1.magnifyingglass"
  static let stats = "waveform.path.ecg"
  static let hear = "speaker.wave.2"
  static let mute = "speaker.slash"
  static let talk = KeyRowSymbols.microphone
  static let window = "macwindow"
  static let app = "app"
  static let command = "filemenu.and.selection"
  static let gestures = "hand.draw"
  static let settings = "gear"
  static let lookAgain = "arrow.clockwise"
  static let openAnother = "laptopcomputer"
  static let disconnect = "xmark"

  /// The way to add a Mac, as its own control wears: the sidebar's row on a Mac, the home's button elsewhere.
  static func addMac(_ here: Here) -> String {
    switch here {
    case .mac: "link"
    case .iPad, .iPhone: "qrcode.viewfinder"
    }
  }
}
