/// Words VoiceOver reads of the files card, counted, so the same words read for the next transfer or offer are a new
/// announcement.
package struct CardAnnouncement: Equatable, Sendable {
  /// The words.
  package var words: String
  /// Which announcement of the visit's it is.
  package var number: Int
}
