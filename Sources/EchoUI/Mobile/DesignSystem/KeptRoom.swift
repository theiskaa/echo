import CoreGraphics

/// The room a files card keeps over it once the person puts away the note it stood under, with its ✕ or its button,
/// so nothing comes under the finger that did it: until the card goes or another note comes. A note that goes by itself
/// leaves none: the card stands right under what shows. Pure.
struct KeptRoom: Equatable, Sendable {
  // How tall the note put away stood; nil once its room is given up.
  private var height: CGFloat?

  /// The room over the card, as tall as the note that stood there; nil for none.
  ///
  /// - Parameters:
  ///   - note: The note that shows there now, whose own room it is then; nil for none.
  ///   - files: Whether the files card shows, where a note would stand over it.
  /// - Returns: The room.
  func over(note: NoteCardState?, files: Bool) -> CGFloat? {
    note == nil && files ? height : nil
  }

  /// The person puts the note away.
  ///
  /// - Parameter note: How tall it stands.
  mutating func putAway(_ note: CGFloat) {
    height = note
  }

  /// What shows has changed: the room is given up where the card keeps none under it.
  ///
  /// - Parameters:
  ///   - note: The note that shows now; nil for none.
  ///   - files: Whether the files card shows, where a note would stand over it.
  mutating func follow(note: NoteCardState?, files: Bool) {
    height = over(note: note, files: files)
  }
}
