import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// The command palette: opened by touch, ⌘K or ⌃⌘K, it covers the picture so nothing typed in it reaches the Mac; a row
/// run closes it and runs once it is gone, as a picker it opens may only come up then; files picked go to where the
/// Mac's pointer last was, or the display's middle.
extension MobileController {
  /// The palette as it draws, while open, from the visit as it stands under it.
  ///
  /// - Parameter listed: The Macs listed as the draw read them.
  /// - Returns: Its state; nil while closed.
  func paletteState(listed: [ListedMac]) -> PaletteState? {
    guard palette.isOpen else {
      return nil
    }
    // As the menus would stand without the palette over the picture.
    let covered = pictureCovered(in: listed, palette: false)
    let menu = menu(covered: covered)
    let visit = paletteVisit
    return PalettePresenter.state(
      PaletteFacts(
        visit: visit,
        items: visit == nil ? nil : windowItems(covered: covered),
        shortcut: keysChoice.keyboard.shortcut,
        showsKeys: menu.showsKeys,
        query: palette.query,
        chosen: palette.chosen,
        typing: palette.typing,
        hardwareKeyboard: hardwareKeyboard
      )
    )
  }

  /// Opens the palette afresh, or closes it if it is open, as ⌘K does both.
  ///
  /// - Parameter typing: Whether its field takes the keys at once, as when the keyboard opened it.
  func openPalette(typing: Bool) {
    palette.toggle(typing: typing, heard: visit?.copiesHeard ?? .zero)
  }

  /// Does what the person did in the palette.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: PaletteEvent) {
    switch event {
    case .query(let query):
      palette.type(query)
    case .typing(let typing):
      palette.focus(typing)
    case .run(let action):
      let runs = shownPalette?.rows.contains { $0.action == action && $0.runs } ?? false
      palette.run(runs ? action : nil)
    case .runChosen:
      palette.run(shownPalette?.lit)
    case .step(let step):
      guard let shown = shownPalette else {
        return
      }
      // The first arrow lights the first row that runs, where nothing was lit yet; the next ones move from it.
      if shown.lit == nil {
        palette.focus(true)
        palette.chosen = shown.chosen
      } else {
        palette.chosen = PalettePresenter.chosen(after: shown, step: step)
      }
    case .escape:
      palette.escape()
    case .close:
      palette.close()
    case .dismissed:
      if let action = palette.dismissed() {
        run(action)
      }
    }
  }

  /// What the system's picker gave: it goes where the Mac's pointer last was, or the display's middle where it was
  /// never placed, as files let go there would.
  ///
  /// - Parameter dropped: The files picked; nil for none.
  func picked(_ dropped: Dropped?) {
    picking = nil
    guard let dropped, let files = visit?.files else {
      return
    }
    let middle = Pointer.position(Self.middleShare)
    let place = stage?.pane.input.pointerPlace ?? PointerPlace(x: middle, y: middle)
    files.drop(x: place.x, y: place.y) { dropped }
  }

  // The palette as it shows now.
  private var shownPalette: PaletteState? {
    paletteState(listed: search.directory.listed)
  }

  // The visit under the palette, while one is under way.
  private var paletteVisit: PaletteVisit? {
    guard let visit, let shown = visit.shown, !shown.ended, let standing = visit.paletteStanding,
      let leave = shown.chrome.trailing
    else {
      return nil
    }
    return PaletteVisit(
      name: shown.chrome.name,
      standing: standing,
      viewer: visit.menu,
      between: stage?.pane.between ?? false,
      displays: shown.chrome.displays,
      shownDisplay: shown.chrome.shownDisplay,
      leave: leave
    )
  }

  // Runs a row, once the palette is gone.
  private func run(_ action: PaletteAction) {
    switch action {
    case .sendFiles:
      picking = .files
    case .sendPhotos:
      picking = .photos
    case .bringCopied:
      visit?.bringCopied(heardSince: palette.heardAtOpen)
    case .toggleControl:
      send(.toggleControl)
    case .showDisplay(let index):
      send(.main(.viewer(.showDisplay(index))))
    case .fit:
      send(.main(.viewer(.scale(.fit))))
    case .actualSize:
      send(.main(.viewer(.scale(.actual))))
    case .toggleSound:
      send(.main(.viewer(.wantSound(visit?.menu.soundHears ?? true))))
    case .toggleStats:
      send(.main(.viewer(.toggleStats)))
    case .toggleKeys:
      send(.toggleKeys)
    case .toggleKeyboard:
      send(.toggleKeyboard)
    case .customizeKeys:
      send(.customizeKeys)
    case .switchPointing:
      send(.switchPointing)
    case .gestures:
      send(.showGestures)
    case .settings:
      send(.openSettings)
    case .openAnotherMac:
      send(.goBack)
      keepColumns(.both)
    case .disconnect:
      send(.main(.viewer(.leave)))
    }
  }

  // Where the display's middle is, as a share of it either way.
  private static let middleShare = 0.5
}
