import SwiftUI

extension TalkState {
  /// What the person said so far: the words that stay as they are in the label's ink, and the ones that may still
  /// change in the second.
  var words: Text {
    let settled = Text(settled)
      .foregroundStyle(Colors.label)
    let open = Text(open)
      .foregroundStyle(Colors.secondaryLabel)
    return Text("\(settled)\(open)")
  }

  /// What a tap on the words does: the word there is to be fixed, and beside them nothing.
  ///
  /// - Parameter send: Receives it.
  /// - Returns: What takes the letter tapped.
  func fixes(_ send: @escaping (KeyRowEvent) -> Void) -> (Int?) -> Void {
    { letter in
      if let letter, hasWords {
        send(.fixWord(at: letter))
      }
    }
  }
}
