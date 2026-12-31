import EchoModel
import EchoWire

/// The card of the Mac's windows as it shows. Pure.
package enum WindowCardPresenter {
  /// The card.
  ///
  /// - Parameters:
  ///   - named: What the Mac named.
  ///   - chrome: The visit's chrome, for the Mac's name and its displays.
  ///   - look: How the windows show.
  ///   - zooms: Whether the picture zooms to a window as it is tapped.
  /// - Returns: What the card draws.
  package static func state(
    _ named: NamedThings,
    chrome: ViewerChromeState,
    look: WindowCardLook,
    zooms: Bool
  ) -> WindowCardState {
    WindowCardState(
      title: WindowCardWords.title,
      windows: named.windows.enumerated()
        .map { place, window in
          WindowCardState.Window(
            id: window.id,
            title: window.title,
            app: window.app,
            icon: named.icon(of: window.app),
            isFront: place == 0
          )
        },
      empty: empty(named, on: chrome.name.inSentence),
      displays: chrome.shownDisplayName == nil ? [] : chrome.displays,
      shownDisplay: chrome.shownDisplay,
      menu: WindowCardWords.menu,
      looks: WindowCardLook.allCases.map(choice),
      look: look,
      zoom: WindowCardWords.zoom,
      zooms: zooms,
      close: WindowCardWords.close
    )
  }

  // Why no window shows: the Mac has none open, or it said nothing yet, as one with an older Echo never does.
  private static func empty(_ named: NamedThings, on mac: String) -> WindowCardState.Empty? {
    guard named.namesWindows else {
      return .init(words: WindowCardWords.silent(mac), isLate: true)
    }
    return named.isAnswered && named.windows.isEmpty ? .init(words: WindowCardWords.empty(mac)) : nil
  }

  private static func choice(_ look: WindowCardLook) -> WindowCardState.Look {
    switch look {
    case .pictures: .init(id: look, name: WindowCardWords.pictures, symbol: "square.grid.2x2")
    case .largePictures: .init(id: look, name: WindowCardWords.largePictures, symbol: "rectangle.grid.1x2")
    case .names: .init(id: look, name: WindowCardWords.names, symbol: "list.bullet")
    }
  }
}
