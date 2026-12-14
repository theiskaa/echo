import SwiftUI

extension RowTint {
  /// The tile in its colour: green as Picture's, blue as Macs', red as recording's.
  var tile: TileLook {
    switch self {
    case .green: .glass(top: Palette.tilePictureTop, foot: Palette.tilePictureFoot)
    case .blue: .glass(top: Palette.tileMacsTop, foot: Palette.tileMacsFoot)
    case .red: .glass(top: Palette.tileRecordingTop, foot: Palette.tileRecordingFoot)
    }
  }
}
