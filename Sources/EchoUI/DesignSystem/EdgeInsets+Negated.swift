import SwiftUI

extension EdgeInsets {
  /// The insets that take these back, so a touch reaches past a view that is laid out at the size it draws.
  var negated: EdgeInsets {
    EdgeInsets(top: -top, leading: -leading, bottom: -bottom, trailing: -trailing)
  }
}
