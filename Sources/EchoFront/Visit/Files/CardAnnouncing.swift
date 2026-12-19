import EchoModel

/// What VoiceOver reads of the files card: what it says once a transfer or an offer ends or waits for the person, read
/// once for each, as it says it, and only while the person can see the card. A redraw saying the same of the same one
/// is read no more; the same words of the next one are read again; what was said while the card was hidden is read as
/// it comes into sight, if the card still says it then. Pure.
package struct CardAnnouncing: Equatable, Sendable {
  // What was read last: which transfer or offer, and its words.
  private var read: Said?

  // One transfer or offer's words.
  private struct Said: Equatable, Sendable {
    var subject: CardSubject
    var words: String
  }

  /// Reads nothing yet.
  package init() {}

  /// What to read now, given the card.
  ///
  /// - Parameters:
  ///   - card: What the card says; nil while it shows nothing.
  ///   - subject: Which transfer or offer it tells of.
  ///   - seen: Whether the person can see it now.
  /// - Returns: The words to read now, or nil.
  package mutating func next(_ card: CornerCardState?, of subject: CardSubject?, seen: Bool) -> String? {
    guard seen, let words = card?.announcement, let subject else {
      return nil
    }
    let said = Said(subject: subject, words: words)
    guard said != read else {
      return nil
    }
    read = said
    return words
  }
}
