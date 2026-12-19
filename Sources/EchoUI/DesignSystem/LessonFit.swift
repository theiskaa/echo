/// One way the trackpad's lesson may stand in its room: the gesture's picture at its size, smaller or none, and how
/// much of its words. The lesson stands the first way that fits (``TrackpadLessonLayout/fits(_:)``). Pure.
struct LessonFit: Hashable {
  /// The gesture's picture.
  enum Figure: Hashable {
    /// At its size: on the pad its full size, in the card on its small pad.
    case full
    /// Smaller, on the pad.
    case small
    /// None.
    case none
  }

  /// How much of the words.
  enum Words: Hashable {
    /// The step's line and the note that it is only practice.
    case whole
    /// The line's short form and the note.
    case short
    /// The line's short form alone.
    case least
  }

  let figure: Figure
  let words: Words
}
