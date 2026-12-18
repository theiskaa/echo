import SwiftUI

/// The card's page while no other Mac is found, or for "Add a Mac…": Echo's mark in grey, what to do on the other
/// Mac, and Open Setup and Look Again.
struct EmptyPage: View {
  let page: EmptyPageState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    PageIntro(title: page.title, detail: page.detail) {
      Button(page.openSetup) { send(.panel(.openSetup)) }
      if let lookAgain = page.lookAgain {
        Button(lookAgain) { send(.main(.lookAgain)) }
      }
    }
    .pageFrame()
  }
}

#if DEBUG
  #Preview("No Macs, Add a Mac, and no key") {
    VStack(spacing: 0) {
      ForEach(PreviewStates.emptyPages, id: \.title) { page in
        EmptyPage(page: page) { _ in }
          .frame(width: 640, height: 360)
          .background(Colors.card)
        Divider()
      }
    }
  }

  #Preview("No Macs, dark") {
    EmptyPage(page: PreviewStates.noMacsPage) { _ in }
      .frame(width: 640, height: 360)
      .background(Colors.card)
      .preferredColorScheme(.dark)
  }
#endif
