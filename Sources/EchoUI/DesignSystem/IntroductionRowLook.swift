import SwiftUI

/// How large a row of the introduction's lists is (``IntroductionRow``). On iOS both are a finger's.
enum IntroductionRowLook {
  /// One of a few things to choose or to do.
  case regular
  /// One of a list that may be long, as the Macs found.
  case compact

  /// The least it takes down.
  var height: CGFloat {
    switch self {
    case .regular: Platform.pick(mac: 86, mobile: 72)
    case .compact: Platform.pick(mac: 62, mobile: 72)
    }
  }

  /// Its tile's side.
  var tile: CGFloat {
    switch self {
    case .regular: Platform.pick(mac: 44, mobile: 40)
    case .compact: Platform.pick(mac: 36, mobile: 40)
    }
  }

  /// Its title.
  var title: Font {
    switch self {
    case .regular: Platform.pick(mac: Font.system(size: 16, weight: .semibold), mobile: Font.headline)
    case .compact: Platform.pick(mac: Font.system(size: 15, weight: .semibold), mobile: Font.headline)
    }
  }
}
