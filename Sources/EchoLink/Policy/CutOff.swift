import EchoWire

/// What Q with a chord held does on a Mac that cuts the person off from it: ⌃⌘Q locks its screen, which Echo can't
/// unlock from another device, and ⇧⌘Q or ⌥⇧⌘Q log out of it, which ends Echo there. Caps Lock and Fn change nothing.
/// The viewer judges with it before it sends, and the shared Mac again before it posts, as only it knows which key is
/// Q on its layout. Pure.
package enum CutOff: Equatable, Sendable {
  /// ⌃⌘Q: the Mac's screen locks, and Echo can't unlock it from here.
  case locks
  /// ⇧⌘Q or ⌥⇧⌘Q: the Mac logs out, which ends Echo there.
  case logsOut

  // The chords that lock the Mac or log out of it, with Q.
  private static let chords: [(modifiers: Modifiers, cut: CutOff)] = [
    ([.control, .command], .locks), ([.shift, .command], .logsOut), ([.option, .shift, .command], .logsOut),
  ]

  /// What Q's key pressed with `modifiers` held would do.
  ///
  /// - Parameter modifiers: The modifiers held, Caps Lock and Fn among them or not.
  /// - Returns: What it would cut off; nil for a chord that cuts nothing off.
  package static func withQ(_ modifiers: Modifiers) -> CutOff? {
    chords.first { $0.modifiers == modifiers.intersection(.chord) }?.cut
  }
}
