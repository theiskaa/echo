import SwiftUI

/// The words a person says as each comes (``TalkTranscript``): the newest letters fade in one after the other, and
/// those already there are drawn as they are, so what is being read never dims.
struct TalkWordsArrive: TextRenderer {
  /// How many letters are in, which runs up to the text's as more come, each fading in over its own turn.
  var arrived: Double

  var animatableData: Double {
    get { arrived }
    set { arrived = newValue }
  }

  /// All of a text there.
  ///
  /// - Parameter text: The text.
  init(_ text: String) {
    // Counted in the smallest units a letter's place may be told in, so its last is never left faint.
    arrived = Double(text.utf16.count)
  }

  func draw(layout: Text.Layout, in context: inout GraphicsContext) {
    let runs = layout.flatMap(\.self)
    let places = runs.flatMap(\.characterIndices)
    guard let first = places.min() else {
      return
    }
    for run in runs {
      // Whole where all of it is there, as the system draws it.
      guard ink(run.characterIndices, from: first) < 1 else {
        context.draw(run)
        continue
      }
      for letter in run {
        var faded = context
        faded.opacity = ink(letter.characterIndices, from: first)
        faded.draw(letter)
      }
    }
  }

  // How far the last of these came in, from 0 to 1.
  private func ink(_ places: [Text.Layout.CharacterIndex], from first: Text.Layout.CharacterIndex) -> Double {
    let last = places.map { first.distance(to: $0) }
      .max()
    return min(max(arrived - Double(last ?? .zero), .zero), 1)
  }
}
