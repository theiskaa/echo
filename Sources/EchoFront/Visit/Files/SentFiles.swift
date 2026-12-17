/// Where files this device sends to a Mac go there, as the person chose, on every Mac: placed where they work, into
/// the document or field in front, or saved in the Mac's Downloads, in Echo. It is for files sent from a picker and
/// pasted with ⌘V; files dropped on the picture always land where they were let go, as the person chose the place.
package enum SentFiles: String, Sendable, CaseIterable {
  /// Placed where the person works, as files let go there are.
  case place
  /// Saved in the Mac's Downloads, in Echo, and put nowhere.
  case save

  /// Whether files sent from a picker or pasted are asked to be kept rather than placed.
  package var keeps: Bool {
    self == .save
  }
}
