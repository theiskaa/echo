import SwiftUI

/// How far something has got, as a ring that fills clockwise from the top: the system's own small ring on a Mac, and
/// one drawn the same way on iOS, where the system's circular style turns as a spinner whatever share is given.
struct ProgressRing: View {
  /// The share done, from 0 to 1.
  let value: Double

  var body: some View {
    #if os(iOS)
      ZStack {
        Circle()
          .stroke(Palette.acting.opacity(ProgressRingLayout.track), lineWidth: ProgressRingLayout.line)
        Circle()
          .trim(from: 0, to: min(max(value, 0), 1))
          .stroke(Palette.acting, style: StrokeStyle(lineWidth: ProgressRingLayout.line, lineCap: .round))
          .rotationEffect(ProgressRingLayout.start)
      }
      .padding(ProgressRingLayout.line / 2)
      .frame(width: ProgressRingLayout.size, height: ProgressRingLayout.size)
      .accessibilityElement()
      .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
    #else
      ProgressView(value: value)
        .progressViewStyle(.circular)
        .controlSize(.mini)
    #endif
  }
}

#if DEBUG
  #Preview("Rings at each share, light and dark") {
    LightAndDark(spacing: Spacing.l) {
      HStack(spacing: Spacing.m) {
        ForEach(ProgressRingLayout.samples, id: \.self) { share in
          ProgressRing(value: share)
        }
      }
      .padding()
    }
  }
#endif
