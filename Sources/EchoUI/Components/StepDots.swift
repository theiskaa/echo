import SwiftUI

/// How far along a few steps are, as dots: those passed and the one under way in the colour given, the one under way
/// drawn long, those to come faint. VoiceOver reads the words given in their place.
struct StepDots: View {
  let count: Int
  let current: Int
  /// What VoiceOver says, "Step 2 of 5".
  let label: String
  /// The colour of the dots.
  var tint = Color.accentColor

  var body: some View {
    HStack(spacing: TrackpadLessonLayout.dotGap) {
      ForEach(0..<count, id: \.self) { step in
        Capsule()
          .fill(tint)
          .opacity(step > current ? TrackpadLessonLayout.dotAhead : 1)
          .frame(
            width: step == current ? TrackpadLessonLayout.dotNow : TrackpadLessonLayout.dot,
            height: TrackpadLessonLayout.dot
          )
      }
    }
    .accessibilityElement()
    .accessibilityLabel(label)
  }
}

#if DEBUG
  #Preview("The second of five") {
    StepDots(count: 5, current: 1, label: "Step 2 of 5")
      .padding()
  }
#endif
