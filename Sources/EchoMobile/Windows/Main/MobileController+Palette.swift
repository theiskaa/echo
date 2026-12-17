import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// The command palette: opened by touch, ⌘K or ⌃⌘K, it holds the picture's input from its open until it is gone, so
/// nothing typed in it reaches the Mac; a row run closes it and runs once it is gone, as a picker it opens may only
/// come up then, and only if it still can, on what it aimed at. A picker holds the input in turn until it goes; files
/// picked go to where the Mac's pointer last was, or the display's middle, only to the visit and the control the
/// picker was opened under.
extension MobileController {
  /// The palette as it draws, while open, from the visit as it stands under it.
  ///
  /// - Parameter listed: The Macs listed as the draw read them.
  /// - Returns: Its state; nil while closed.
  func paletteState(listed: [ListedMac]) -> PaletteState? {
    guard palette.isOpen else {
      return nil
    }
    return PalettePresenter.state(paletteFacts(listed: listed, query: palette.query))
  }

  /// Opens the palette afresh, or closes it if it is open, as ⌘K does both; not while a picker it opened is up. The
  /// picture's input is held at once.
  ///
  /// - Parameter typing: Whether its field takes the keys at once, as when the keyboard opened it.
  func openPalette(typing: Bool) {
    guard picking == nil else {
      return
    }
    palette.toggle(typing: typing, heard: visit?.copiesHeard ?? .zero)
    holdInputNow()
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
      palette.run(runs ? aimed(action) : nil)
      holdInputNow()
    case .runChosen:
      // Return runs the row lit, or, as it starts the keyboard's part where it opened by touch, the first that runs.
      let shown = shownPalette
      let row = shown?.lit ?? shown?.chosen
      palette.run(row.map(aimed))
      holdInputNow()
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
      holdInputNow()
    case .close:
      palette.close()
      holdInputNow()
    case .dismissed:
      if let run = palette.dismissed() {
        perform(run)
      }
      holdInputNow()
    }
  }

  /// What the system's picker gave: it goes where the Mac's pointer last was, or the display's middle where it was
  /// never placed, as files let go there would, only while the visit and the control it was opened under still hold,
  /// both now and once the files are handed over. The picker's hold on the picture's input goes.
  ///
  /// - Parameter dropped: The files picked; nil for none.
  func picked(_ dropped: Dropped?) {
    let request = pickRequest
    pickRequest = nil
    holdInputNow()
    guard let request, let dropped, let visit, let files = visit.files else {
      return
    }
    let middle = Pointer.position(Self.middleShare)
    let place = stage?.pane.input.pointerPlace ?? PointerPlace(x: middle, y: middle)
    files.drop(
      x: place.x,
      y: place.y,
      at: request.place,
      holds: { [weak visit] in request.holds(over: visit?.shown) },
      read: { dropped }
    )
  }

  // The palette as it shows now.
  private var shownPalette: PaletteState? {
    paletteState(listed: search.directory.listed)
  }

  // What the palette is drawn from, with what is typed.
  private func paletteFacts(listed: [ListedMac], query: String) -> PaletteFacts {
    // As the menus would stand without the palette over the picture.
    let covered = pictureCovered(in: listed, palette: false)
    let menu = menu(covered: covered)
    let visit = paletteVisit
    return PaletteFacts(
      visit: visit,
      items: visit == nil ? nil : windowItems(covered: covered),
      shortcut: keysChoice.keyboard.shortcut,
      showsKeys: menu.showsKeys,
      query: query,
      chosen: palette.chosen,
      typing: palette.typing,
      hardwareKeyboard: hardwareKeyboard
    )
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

  // A row's action with what it aims at: a Show row's display by its id.
  private func aimed(_ action: PaletteAction) -> PaletteRun {
    PaletteRun(action, among: displayIDs)
  }

  // The ids of the Mac's displays, in the order the palette lists them.
  private var displayIDs: [UInt32] {
    visit?.shown?.chrome.displayIDs ?? []
  }

  // A row run as the palette left, once it is gone: only if it still runs now, on the display it aimed at, wherever
  // that stands now.
  private func perform(_ run: PaletteRun) {
    guard let action = run.action(among: displayIDs) else {
      return
    }
    let rows = PalettePresenter.state(paletteFacts(listed: search.directory.listed, query: ""))
      .rows
    guard rows.contains(where: { $0.action == action && $0.runs }) else {
      return
    }
    self.run(action)
  }

  // Runs a row, once the palette is gone.
  private func run(_ action: PaletteAction) {
    switch action {
    case .sendFiles:
      pick(.files)
    case .sendPhotos:
      pick(.photos)
    case .bringCopied:
      visit?.bringCopied(heardSince: palette.heardAtOpen)
    case .toggleControl:
      send(.toggleControl)
    case .showDisplay(let index):
      if displayIDs.indices.contains(index) {
        send(.main(.viewer(.showDisplay(displayIDs[index]))))
      }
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

  // Opens a picker over the visit, brought back in front first where the list of Macs was over it, as the files go
  // where its pointer is; bound to the visit, its control and the display it shows as they stand now.
  private func pick(_ picker: FilePicker) {
    if pictureCovered(in: search.directory.listed, palette: false) {
      send(.showVisit)
    }
    guard let shown = visit?.shown, let place = visit?.place else {
      return
    }
    pickRequest = PickRequest(picker, over: shown, at: place)
  }

  // Where the display's middle is, as a share of it either way.
  private static let middleShare = 0.5
}
