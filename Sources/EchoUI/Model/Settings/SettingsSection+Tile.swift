import SwiftUI

extension SettingsSection {
  /// The section's icon, in the Mac's sidebar as on iOS's first page: its colour, or Echo's own icon for About.
  var tile: TileLook {
    switch self {
    case .sharing: .glass(top: Palette.tileSharingTop, foot: Palette.tileSharingFoot)
    case .macs: .glass(top: Palette.tileMacsTop, foot: Palette.tileMacsFoot)
    case .picture: .glass(top: Palette.tilePictureTop, foot: Palette.tilePictureFoot)
    case .keyboard: .glass(top: Palette.tileKeyboardTop, foot: Palette.tileKeyboardFoot)
    case .touch: .glass(top: Palette.tileTouchTop, foot: Palette.tileTouchFoot)
    case .about: .appIcon
    }
  }
}
