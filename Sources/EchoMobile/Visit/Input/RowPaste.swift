import EchoLink

/// What the keys row's Paste did.
nonisolated enum RowPaste: Equatable {
  /// What was copied here went, then its ⌘V.
  case pasted
  /// Nothing went, for this reason.
  case missed(PasteMiss)
  /// Nothing went, as the person doesn't control the Mac.
  case watching
}
