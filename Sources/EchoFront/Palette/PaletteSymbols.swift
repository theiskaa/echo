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
  static let fit = "arrow.down.right.and.arrow.up.left"
  static let actualSize = "1.magnifyingglass"
  static let stats = "waveform.path.ecg"
  static let hear = "speaker.wave.2"
  static let mute = "speaker.slash"
  static let gestures = "hand.draw"
  static let settings = "gear"
  static let openAnother = "laptopcomputer"
  static let disconnect = "xmark"
}
