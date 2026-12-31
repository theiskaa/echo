import SwiftUI

/// Why the card of the Mac's windows shows none, in their place: at once where the Mac has none open, and a moment late
/// where it said nothing, so the words never flash before its answer.
struct WindowCardEmpty: View {
  let empty: WindowCardState.Empty
  @State private var shows = false

  var body: some View {
    Text(empty.words)
      .font(Typography.rowLastCommand)
      .foregroundStyle(Colors.secondaryLabel)
      .multilineTextAlignment(.center)
      .opacity(shows ? 1 : 0)
      .accessibilityHidden(!shows)
      .onAppear {
        withAnimation(empty.isLate ? Motion.lateWords : Motion.strong(Motion.crossFade)) {
          shows = true
        }
      }
  }
}

#if DEBUG
  #Preview("No windows open, and a Mac that said nothing, a moment late") {
    VStack(spacing: Spacing.xl) {
      WindowCardEmpty(empty: .init(words: "Everly’s MacBook Pro has no windows open."))
      WindowCardEmpty(
        empty: .init(words: "No windows came from Everly’s MacBook Pro. It may need a newer Echo.", isLate: true)
      )
    }
    .padding()
  }
#endif
