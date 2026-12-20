import SwiftUI

extension RowTint {
  /// The tile in its colour: green as Picture's, blue as Macs', red as recording's.
  var tile: TileLook {
    switch self {
    case .green: .glass(top: Colors.tilePictureTop, foot: Colors.tilePictureFoot)
    case .blue: .glass(top: Colors.tileMacsTop, foot: Colors.tileMacsFoot)
    case .red: .glass(top: Colors.tileRecordingTop, foot: Colors.tileRecordingFoot)
    }
  }
}
