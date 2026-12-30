#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The card of the Mac's windows, their pictures two to a line, on a Mac with two displays, before their apps'
    /// icons come.
    static var windowCard: WindowCardState {
      WindowCardState(
        title: "Windows",
        windows: windowNames.enumerated()
          .map { place, name in
            let id = UInt32(place + 1)
            return WindowCardState.Window(
              id: id,
              title: name.title,
              app: name.app,
              isFront: place == 0
            )
          },
        displays: [DisplayChoice(id: 1, name: "Built-in Display"), DisplayChoice(id: 2, name: "Studio Display")],
        shownDisplay: 1,
        menu: "How Windows Show",
        looks: [
          .init(id: .pictures, name: "Pictures", symbol: "square.grid.2x2"),
          .init(id: .largePictures, name: "Large Pictures", symbol: "rectangle.grid.1x2"),
          .init(id: .names, name: "Names", symbol: "list.bullet"),
        ],
        zoom: "Zoom to Window",
        close: "Close"
      )
    }

    /// The card in each of its looks, on a Mac with one display, and with no windows.
    static var windowCards: [(name: String, state: WindowCardState)] {
      [
        ("windows", windowCard),
        ("windows-large", variant(windowCard) { $0.look = .largePictures }),
        ("windows-names", variant(windowCard) { $0.look = .names }),
        (
          "windows-few",
          variant(windowCard) {
            $0.windows = Array($0.windows.prefix(3))
            $0.displays = []
          }
        ),
        (
          "windows-none",
          variant(windowCard) {
            $0.windows = []
            $0.displays = []
            $0.empty = .init(words: "Everly’s MacBook Pro has no windows open.")
          }
        ),
      ]
    }

    /// The Mac's picture while controlling, the card of its windows open on the keys row.
    static func mobileWindows(_ card: WindowCardState) -> MobileMainState {
      var row = keyRow
      row.windows = card
      var state = mobileKeys(row)
      state.windowItems?.windows = WindowsButtonState(title: card.title, isOpen: true)
      return state
    }

    /// What of the windows lies past the card's edges while they are scrolled halfway.
    static var windowFades: ScrollFades {
      var fades = ScrollFades()
      fades.top = WindowCardLayout.fade
      fades.foot = WindowCardLayout.fade
      return fades
    }

    /// The Mac's picture while controlling, Windows and Last Window among the person's keys, so the bar has no button
    /// for the card, closed or open.
    ///
    /// - Parameter opens: Whether the card is open.
    /// - Returns: The window.
    static func mobileWindowKeys(opens: Bool) -> MobileMainState {
      var row = keyRowWindowKeys
      row.windows = opens ? windowCard : nil
      if let key = row.caps.firstIndex(where: { $0.key == .windows }) {
        row.caps[key].isOn = opens
        row.caps[key].value = opens ? "Shown" : "Hidden"
      }
      var state = mobileKeys(row)
      state.windowItems?.windows = nil
      state.windowItems?.menuWindows = WindowsButtonState(title: windowCard.title, isOpen: opens)
      return state
    }

    /// The pictures of the card's windows, all but the last one's, made up: a window's bar over lines of words.
    @MainActor static var windowPictures: WindowPictures {
      let pictures = WindowPictures()
      pictures.stands = windowStands
      for place in windowNames.indices.dropLast() {
        if let picture = windowPicture(place) {
          pictures.show(picture, of: UInt32(place + 1))
        }
      }
      return pictures
    }

    // Where the windows would stand in a phone's picture at Fit, the last on another display.
    private static func windowStands(_ window: UInt32) -> CGRect? {
      let turn = CGFloat(window)
      let down = turn * 37
      return window < windowNames.count
        ? CGRect(x: 200 - turn * 28, y: 130 + down.truncatingRemainder(dividingBy: 90), width: 170, height: 110)
        : nil
    }

    private static let windowNames: [(title: String, app: String)] = [
      ("Trails — TrailMap.swift", "Xcode"), ("Winter in Alpstein: four days, hut to hut", "Safari"),
      ("Packing list", "Notes"), ("Nora", "Messages"), ("film-cut.mov", "QuickTime Player"),
      ("Documents", "Finder"), ("Budget", "Numbers"),
    ]

    // A window's top: a line in its app's colour over grey ones.
    @MainActor private static func windowPicture(_ place: Int) -> CGImage? {
      let colours: [Color] = [.orange, .teal, .blue]
      let window = VStack(alignment: .leading, spacing: Spacing.s) {
        ForEach(0..<7, id: \.self) { line in
          Capsule()
            .fill(line == 0 ? colours[place % colours.count] : .gray.opacity(0.35))
            .frame(width: CGFloat(60 + (line * 37 + place * 23) % 90), height: Spacing.s)
        }
      }
      .padding()
      .frame(width: 200, height: 160, alignment: .topLeading)
      .background(.white)
      let renderer = ImageRenderer(content: window)
      renderer.scale = 3
      return renderer.cgImage
    }
  }
#endif
