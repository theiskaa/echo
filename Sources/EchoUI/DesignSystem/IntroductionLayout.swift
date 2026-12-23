import SwiftUI

/// How large a room the introduction and the splash have, which decides their measures.
enum IntroductionLayout {
  /// From this width a room is wide, as an iPad's and iPhone Duo's inside.
  static let wideFrom: CGFloat = 700
  /// From this height a room is tall, as an iPhone's and an iPad's, 744 points at the least with an iPad mini on its
  /// side; iPhone Duo's are 678 on its cover and 669 inside.
  static let tallFrom: CGFloat = 700
}
