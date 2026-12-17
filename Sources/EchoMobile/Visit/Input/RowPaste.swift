import EchoLink

/// What the keys row's Paste did.
nonisolated enum RowPaste: Equatable {
  /// What was copied here went, then its ⌘V.
  case pasted
  /// Nothing went, for this reason.
  case missed(PasteMiss)
  /// Nothing went, as the person doesn't control the Mac.
  case watching
  /// Nothing went, as a V held on the keyboard, a ⌘V among them, comes up first.
  case keyHeld
}
