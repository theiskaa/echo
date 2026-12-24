import SwiftUI

/// How the pairing code is drawn: in Echo's own two shapes, a dot for each dark module and a ring round a disc for
/// each corner mark, with Echo's mark in a clear circle in the middle.
enum QRCodeLook {
  /// What each dot leaves clear on every side, of a module's side, so two dots side by side still read as two.
  static let dotInset: CGFloat = 0.05
  /// The most of the code's modules the clear circle in the middle may take: well inside what level Q restores, so
  /// a glare over a tenth of the code still reads.
  static let markCover = 0.07
  /// How finely the clear circle's radius grows, in modules, as it is fitted to that share.
  static let markStep: CGFloat = 0.25
  /// The square Echo's mark is drawn in, against the clear circle's width: a little wider, as the mark takes only
  /// the square's middle.
  static let markSquare: CGFloat = 1.08
  /// A corner mark's side, in modules, as the QR standard has it.
  static let eye = 7
  /// How far in from a corner mark's edge its ring's hole starts, in modules.
  static let eyeHole: CGFloat = 1
  /// How far in from a corner mark's edge the disc inside its ring starts, in modules.
  static let eyeDisc: CGFloat = 2
  /// How many modules a side the ghost of a code has: about as many as the code that shows there.
  static let ghostSide = 49
  /// How much of the text's colour the ghost takes, and how far out of focus it is, in points: enough to read as a code
  /// gone, too little to look for a camera with.
  static let ghostOpacity = 0.14
  static let ghostBlur: CGFloat = 3
}
