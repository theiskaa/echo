import SwiftUI

/// Forget… in red, last on a Mac's page on the Mac, which asks first.
struct MacPageForget: View {
  let forget: MacForgetState
  let send: (MainEvent) -> Void
  // Forget… once clicked, while its question is up.
  @State private var forgetting: MacForgetState?

  var body: some View {
    Button(forget.title) {
      forgetting = forget
    }
    .buttonStyle(.plain)
    .font(Typography.body)
    .foregroundStyle(Colors.destructiveInk)
    .forgetQuestion($forgetting) { send(.forget($0)) }
  }
}

#if DEBUG
  #Preview("Forget…, light and dark") {
    LightAndDark {
      MacPageForget(forget: PreviewStates.macForget) { _ in }
        .padding()
        .background(Colors.card)
    }
  }
#endif
