/// What the trackpad's flat face is textured with, while one is chosen from several: today's faint grain, or one of
/// the textures under a clear border. Only a debug launch picks one; every other build draws today's.
public enum PadTexture: String, CaseIterable, Equatable, Sendable {
  /// Today's: a faint grain and a hairline round the pad.
  case today
  /// A fine matte grain, each grain a pixel of the screen, as sand-blasted glass.
  case grain
  /// A fine grid of dots.
  case dots
  /// Fine diagonal lines.
  case lines
  /// Fine specks scattered as an etched glass trackpad's, each a different size and strength.
  case etched
}
