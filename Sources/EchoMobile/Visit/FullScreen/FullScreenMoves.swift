/// What moves the picture in full screen to the rest of the Mac's screen, in Trackpad mode, as the person chose it in
/// Settings › Full Screen, in the order Settings lists them. Kept by its word.
nonisolated enum FullScreenMoves: String, CaseIterable, Sendable {
  /// The pointer as it nears the glass's edge, as it moves any zoomed picture.
  case edge
  /// The pointer wherever it goes: the picture stands where the pointer is on the Mac's screen.
  case pointer
}
