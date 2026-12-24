extension Motion {
  /// One swing of the password box's shake at a locked Mac, four of them dying out over 0.32 s: quick enough to read
  /// as "no" rather than as motion to follow.
  static let unlockSwing = 0.08
  /// How much of the last swing's reach each swing keeps as the shake dies out.
  static let unlockSwingFade = 0.6
}
