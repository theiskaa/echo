import SwiftUI

extension SettingsSection {
  /// The section's icon, in the Mac's sidebar as on iOS's first page: its colour, or Echo's own icon for About.
  var tile: TileLook {
    switch self {
    case .sharing: .glass(top: Colors.tileSharingTop, foot: Colors.tileSharingFoot)
    case .macs: .glass(top: Colors.tileMacsTop, foot: Colors.tileMacsFoot)
    case .picture: .glass(top: Colors.tilePictureTop, foot: Colors.tilePictureFoot)
    case .keyboard: .glass(top: Colors.tileKeyboardTop, foot: Colors.tileKeyboardFoot)
    case .touch: .glass(top: Colors.tileTouchTop, foot: Colors.tileTouchFoot)
    case .about: .appIcon
    }
  }
}
