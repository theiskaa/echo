import SwiftUI

/// The fades of what gives way in one place, on their own times whatever the change's: out at once, and in only once
/// what stood there is gone. What is called back as it goes comes back at once, as what was to come is barely there.
struct PlaceFade: ViewModifier {
  let shows: Bool
  /// How far from under its place it comes; none and it only fades.
  var rise: CGFloat = .zero
  @State private var came = false

  func body(content: Content) -> some View {
    content
      .transaction {
        $0.animation = shows && !came ? Motion.swapComing : Motion.swapGoing
      } body: {
        $0
          .opacity(shows ? 1 : 0)
          .offset(y: shows || came ? .zero : rise)
      }
      .onChange(of: shows, initial: true) {
        if shows {
          came = true
        }
      }
  }
}

#if DEBUG
  #Preview("Shown, and gone") {
    HStack {
      ForEach([true, false], id: \.self) { shows in
        Text(PreviewStates.stayWord)
          .modifier(PlaceFade(shows: shows))
      }
    }
    .padding()
  }
#endif
