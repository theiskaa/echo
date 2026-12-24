import SwiftUI

extension FindingHelpState {
  /// A step as a row of the card, under the card's title where it is the first, with no line between the two.
  struct Row: Identifiable {
    let number: Int
    let heading: String?
    let text: AttributedString

    var id: Int {
      number
    }
  }

  /// The steps, from the top.
  var rows: [Row] {
    steps.enumerated()
      .map { place, step in
        Row(number: place + 1, heading: place == 0 ? title : nil, text: step)
      }
  }
}
