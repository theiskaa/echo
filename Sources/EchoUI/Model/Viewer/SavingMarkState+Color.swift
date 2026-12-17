import SwiftUI

extension SavingMarkState.Tone {
  /// The mark's ink, as the palette colours its meaning.
  var color: Color {
    switch self {
    case .chosen: Palette.saving
    case .heat: Palette.waiting
    }
  }
}
