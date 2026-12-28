import SwiftUI

extension RowTint {
  /// The tile in its colour: green as Picture's, blue as Devices', red as a recording's light, and
  /// pink, which no other icon has.
  var tile: TileLook {
    switch self {
    case .green: TileLook(top: Colors.tilePictureTop, foot: Colors.tilePictureFoot)
    case .blue: TileLook(top: Colors.tileMacsTop, foot: Colors.tileMacsFoot)
    case .red: TileLook(top: Colors.tileRecordingTop, foot: Colors.tileRecordingFoot)
    case .pink: TileLook(top: Colors.tileHapticsTop, foot: Colors.tileHapticsFoot)
    }
  }
}
