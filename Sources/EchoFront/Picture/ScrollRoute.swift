import EchoWire

/// Where a trackpad's or a mouse's scroll over the picture goes, as a browser zooms with ⌘ held: while controlling,
/// to the Mac with whatever modifiers are held, ⌘ included, as Mac apps zoom on it; while watching, with ⌘ it zooms
/// the picture about the pointer, and without it, ⌃ and ⌥ included, it moves the view. Pure.
package enum ScrollRoute: Equatable {
  /// The scroll goes to the Mac.
  case mac
  /// The scroll zooms the picture about the pointer (``PictureZoom/scrolled(_:lines:)``).
  case zoom
  /// The scroll moves the view here.
  case view

  /// The way a scroll goes, decided as it begins.
  ///
  /// - Parameters:
  ///   - controlling: Whether the person controls the Mac.
  ///   - held: The modifiers held as it begins.
  package init(controlling: Bool, held: Modifiers) {
    if controlling {
      self = .mac
    } else {
      self = held.contains(.command) ? .zoom : .view
    }
  }
}
