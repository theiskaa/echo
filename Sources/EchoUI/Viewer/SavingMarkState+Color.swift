import SwiftUI

extension SavingMarkState.Tone {
  /// The mark's ink, as ``Colors`` colours its meaning.
  var color: Color {
    switch self {
    case .chosen: Colors.saving
    case .heat: Colors.waiting
    }
  }
}
