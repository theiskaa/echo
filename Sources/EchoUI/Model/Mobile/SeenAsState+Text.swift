import SwiftUI

extension SeenAsState {
  /// The line: what the Mac will see this device as, a sentence that ends with its name, the name in the stronger
  /// ink.
  ///
  /// - Parameters:
  ///   - quiet: The sentence's ink.
  ///   - strong: The name's ink.
  /// - Returns: The line as it is drawn.
  func text(quiet: Color, strong: Color) -> AttributedString {
    var lead = AttributedString(lead + " ")
    lead.foregroundColor = quiet
    var name = AttributedString(name)
    name.foregroundColor = strong
    var end = AttributedString(".")
    end.foregroundColor = quiet
    return lead + name + end
  }
}
