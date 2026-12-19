/// This Mac's sharing as an install hands it over, kept in the install's journal: what the person chose, and whether
/// the copy before shared by it, so the new copy takes over only when it shares as that copy did.
nonisolated struct HandoffSharing: Codable, Equatable, Sendable {
  /// Whether the person chose to share this Mac.
  let chosen: Bool
  /// Whether the copy before shared it as it closed for the update: one that couldn't, as without this Mac's key, hands
  /// over no sharing to keep.
  let serving: Bool
}
