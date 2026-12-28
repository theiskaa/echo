#if DEBUG
  import SwiftUI

  /// States for previews, in the words the app uses.
  enum PreviewStates {
    /// How wide rows on a group are drawn in the previews of each.
    static let formWidth: CGFloat = 616

    /// A window's own background, as a sheet's.
    static var windowGround: Color {
      #if os(macOS)
        Color(platform: .windowBackgroundColor)
      #else
        Color(platform: .systemGroupedBackground)
      #endif
    }

    static func variant<State>(_ original: State, _ change: (inout State) -> Void) -> State {
      var state = original
      change(&state)
      return state
    }
  }
#endif
