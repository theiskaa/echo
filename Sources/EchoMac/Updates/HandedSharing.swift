/// What the copy an update replaced said of this Mac's sharing, as the new copy reads it from the install's journal.
nonisolated enum HandedSharing: Equatable, Sendable {
  /// Nothing, as a copy from before this was said: the new copy goes by its own choices.
  case unsaid
  /// What it said.
  case said(HandoffSharing)
  /// The journal couldn't be read, or isn't this install's: nothing is known, so nothing is taken over.
  case unreadable
}
