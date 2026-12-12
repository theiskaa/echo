import SwiftUI

extension SeenAsState {
  /// The line as it is drawn: the sentence, with the device's name where it last stands in it in the stronger ink.
  ///
  /// - Parameters:
  ///   - quiet: The sentence's ink.
  ///   - strong: The name's ink.
  /// - Returns: The line.
  func text(quiet: Color, strong: Color) -> AttributedString {
    var text = AttributedString(sentence)
    text.foregroundColor = quiet
    if let name = text.range(of: name, options: .backwards) {
      text[name].foregroundColor = strong
    }
    return text
  }
}
