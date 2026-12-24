import EchoLink

/// What the keys row's Paste did.
nonisolated enum RowPaste: Equatable {
  /// What was copied here went with its ⌘V.
  case pasted
  /// Nothing went, for this reason.
  case missed(PasteMiss)
  /// Nothing went, as the person doesn't control the Mac.
  case watching
  /// Nothing went, as a V held on the keyboard, a ⌘V among them, comes up first.
  case keyHeld
  /// Nothing went, as a pause kept what was typed just before it from the Mac; asked for again, it goes.
  case afterKept
}
