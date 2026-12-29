/// Where the on-screen keyboard stands for the person at the picture.
nonisolated enum OnScreenKeyboard {
  /// Not asked for, or put away.
  case away
  /// Up while controlling, or over a pause control comes back from.
  case up
  /// Gone for a moment, while the person talks to type, looks elsewhere or has something over the picture: it comes
  /// back once they are done and control a live picture again.
  case returns
}
