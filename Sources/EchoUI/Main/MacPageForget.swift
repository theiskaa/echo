import SwiftUI

/// Forget… in red, last on a Mac's page on the Mac, which asks first with Settings' question and words.
struct MacPageForget: View {
  let forget: MacForgetState
  let send: (MainEvent) -> Void
  // The Mac Forget… was clicked for, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    Button(forget.title) {
      forgetting = forget.mac
    }
    .buttonStyle(.plain)
    .font(Typography.body)
    .foregroundStyle(Palette.destructive)
    .forgetQuestion($forgetting, forget: forget.confirm) { send(.forget($0)) }
  }
}

#if DEBUG
  #Preview("Forget…, light and dark") {
    LightAndDark {
      MacPageForget(forget: PreviewStates.macForget) { _ in }
        .padding()
        .background(Palette.card)
    }
  }
#endif
