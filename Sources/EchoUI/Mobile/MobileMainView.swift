import SwiftUI

/// The iPad's window: its Macs in a sidebar, and beside them the page of the one chosen or the page for adding one.
public struct MobileMainView: View {
  let state: MobileMainState
  let send: (MobileEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the window's content.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  public init(state: MobileMainState, send: @escaping (MobileEvent) -> Void) {
    self.state = state
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    NavigationSplitView {
      MobileSidebar(state: state, send: send)
    } detail: {
      stage
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.card)
    }
  }

  @ViewBuilder private var stage: some View {
    switch state.stage {
    case .mac(let page):
      MacPage(page: page) { send(.main($0)) }
        .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .add(let page):
      AddMacPage(page: page, send: send)
        .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .message(let message):
      ViewerMessageView(message: message, ground: Palette.card) { send(.main(.viewer($0))) }
    }
  }
}

#if DEBUG
  #Preview("Every state") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileMains, id: \.name) { sample in
          MobileMainView(state: sample.state) { _ in }
            .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
  }

  #Preview("Every state, dark") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileMains, id: \.name) { sample in
          MobileMainView(state: sample.state) { _ in }
            .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
    .preferredColorScheme(.dark)
  }
#endif
