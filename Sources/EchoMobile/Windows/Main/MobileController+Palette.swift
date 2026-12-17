import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// The command palette: opened by touch, ⌘K or ⌃⌘K, it holds the picture's input from its open until it is gone, so
/// nothing typed in it reaches the Mac; a row run closes it and runs once it is gone, as a picker it opens may only
/// come up then, and only if it still can, on what it aimed at. A picker holds the input in turn until it goes,
/// watching or controlling; files picked go as ``SendRule`` says: saved to the visit the picker was opened over, or
/// placed where the Mac's pointer last was, or the display's middle, under the control the picker was opened under or
/// that Echo takes for them as they are picked.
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
    settlePalette()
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
      palette.run(running(action))
      settlePalette()
    case .runChosen:
      // Return runs the row lit, or, as it starts the keyboard's part where it opened by touch, the first that runs.
      let shown = shownPalette
      palette.run(running(shown?.lit ?? shown?.chosen))
      settlePalette()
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
      settlePalette()
    case .close:
      palette.close()
      settlePalette()
    case .appeared:
      palette.appeared()
    case .dismissed:
      if let run = palette.dismissed() {
        perform(run)
      }
      holdInputNow()
    }
  }

  // The palette's hold on the picture's input follows it at once; left with nothing of it on screen, as when it
  // closed before it ever came, it is gone now, and the row run, if any, runs now.
  private func settlePalette() {
    if let run = palette.settled() {
      perform(run)
    }
    holdInputNow()
  }

  /// What the system's picker gave, as ``SendRule`` routes it now: saved in the Mac's Downloads, in Echo, watching or
  /// controlling, while the visit it was opened over holds; or placed where the Mac's pointer last was, or the
  /// display's middle where it was never placed, as files let go there would, while the control it was opened under
  /// holds, or, picked while watching, once Echo took control for them, which the note says. Where control can't be
  /// taken, as the Mac locked meanwhile, nothing goes and the note says so; no take waits for later. Each holds both
  /// now and once the files are handed over. Cancelled, nothing changes. The picker's hold on the picture's input goes.
  ///
  /// - Parameter dropped: The files picked; nil for none.
  func picked(_ dropped: Dropped?) {
    let request = pickRequest
    pickRequest = nil
    holdInputNow()
    guard let request, let dropped, let visit, let files = visit.files, let route = visit.sendRoute else {
      return
    }
    switch route {
    case .save:
      files.send(dropped, holds: { [weak visit] in request.sameVisit(visit?.shown) })
    case .place:
      // Control taken by hand since a picker opened while watching counts from then.
      let since = request.controlled ? request.switches : visit.shown?.switches ?? request.switches
      place(dropped, at: request.place, on: files) { [weak visit] in request.holds(over: visit?.shown, since: since) }
    case .takeThenPlace:
      guard visit.takeForFiles(), let since = visit.shown?.switches else {
        return
      }
      place(dropped, at: request.place, on: files) { [weak visit] in request.holds(over: visit?.shown, since: since) }
    case .refused:
      if !request.controlled, let name = visit.shown?.chrome.name {
        visit.say(ViewerWords.couldntTake(name))
      }
    }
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
      recents: preferences.paletteRecents,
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
      displayIDs: shown.chrome.displayIDs,
      shownDisplay: shown.chrome.shownDisplay,
      leave: leave
    )
  }

  // The run of the row shown with an action, if it runs now.
  private func running(_ action: PaletteAction?) -> PaletteRun? {
    shownPalette?.rows
      .first { $0.action == action && $0.runs }
      .map(PaletteRun.init)
  }

  // A row run as the palette left, once it is gone: only if it still runs now, as it was named when run. The picture
  // has its input back first, so a keyboard a row brings up comes over a live picture, but for a picker, which takes
  // the palette's hold over as it is, so nothing typed between them reaches the Mac.
  private func perform(_ run: PaletteRun) {
    let rows = PalettePresenter.state(paletteFacts(listed: search.directory.listed, query: ""))
      .rows
    guard run.runs(among: rows) else {
      return
    }
    preferences.paletteRecents = PaletteRecents.noting(run.action, in: preferences.paletteRecents)
    switch run.action {
    case .sendFiles, .sendPhotos: break
    default: holdInputNow()
    }
    self.run(run.action)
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
    case .showDisplay(let id):
      send(.main(.viewer(.showDisplay(id))))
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

  // Places files picked where the Mac's pointer last was, or the display's middle, on the display aimed at as the
  // picker opened, while `holds` says so.
  private func place(
    _ dropped: Dropped,
    at aimed: DisplayPlace,
    on files: VisitFiles,
    holds: @escaping @MainActor @Sendable () -> Bool
  ) {
    let middle = Pointer.position(Self.middleShare)
    let place = stage?.pane.input.pointerPlace ?? PointerPlace(x: middle, y: middle)
    files.drop(x: place.x, y: place.y, at: aimed, holds: holds, sent: true) { dropped }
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
