import SwiftUI

extension SettingsSection {
  /// The section's icon in its colour, in the Mac's sidebar and on iOS's first page.
  var tile: TileLook {
    switch self {
    case .general: TileLook(top: Colors.tileGeneralTop, foot: Colors.tileGeneralFoot)
    case .thisMac, .macs: TileLook(top: Colors.tileMacsTop, foot: Colors.tileMacsFoot)
    case .picture, .fullScreen: TileLook(top: Colors.tilePictureTop, foot: Colors.tilePictureFoot)
    case .keyboard: TileLook(top: Colors.tileKeyboardTop, foot: Colors.tileKeyboardFoot)
    case .touch: TileLook(top: Colors.tileTouchTop, foot: Colors.tileTouchFoot)
    case .permissions: TileLook(top: Colors.tilePermissionsTop, foot: Colors.tilePermissionsFoot)
    }
  }
}
