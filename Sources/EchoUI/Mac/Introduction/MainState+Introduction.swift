import SwiftUI

extension MainState {
  /// How the introduction's page comes or goes as it is first in this state, or first not: drawn out of the card and
  /// back into it, or at once. Only Finish setting up's page is drawn as it comes, as every other is there from the
  /// window's first frame; and none is as it goes to another Mac, whose message or picture takes its place in the same
  /// frame.
  var drawsIntroduction: Bool {
    if let introduction {
      return introduction.frame.step == .use
    }
    return switch stage {
    case .connecting, .message, .picture: false
    case .reading, .mac, .pair: true
    }
  }

  /// The card's insets in the window, with the title band over it.
  var cardInsets: EdgeInsets {
    let inset = WindowChrome.cardInset * chromeShare
    return EdgeInsets(
      top: WindowChrome.titleBand * chromeShare,
      leading: MainLayout.sidebarRoom(sidebar.mode) + MainLayout.cardLeading(sidebar.mode) * chromeShare,
      bottom: inset,
      trailing: inset
    )
  }
}
