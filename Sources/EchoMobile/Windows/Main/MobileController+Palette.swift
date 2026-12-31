import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// The command palette: opened by touch, ⌘K or ⌃⌘K, it holds the picture's input from its open until it is gone, so
/// nothing typed in it reaches the Mac; a row run closes it and runs once it is gone, as a picker it opens may only
/// come up then, and only if it still can, on what it aimed at. A picker holds the input in turn until it goes
/// (``PickedFiles``).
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

  /// Opens the palette afresh; not behind a sheet, a card, a picker or the introduction, where it would come up unseen.
  /// While it is open ⌘K is its field's, which closes it (``PaletteKeyRule``). The picture's input is held at once.
  func openPalette() {
    // The press that opened it comes here once more when its field takes the keys, as K repeats or is let go.
    guard covers.mayOpen else {
      return
    }
    palette.toggle(heard: visit?.copiesHeard ?? .zero)
    fullScreen.clear()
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
      // Return runs the row chosen, lit or not: where it opened by touch, the first that runs, as it starts the
      // keyboard's part.
      palette.run(running(shownPalette?.chosen))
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
    case .wantsIcon(let thing):
      if let visit, let wanted = visit.named.iconWanted(for: thing) {
        visit.wantIcon(wanted)
      }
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
    tellNamed()
    if let run = palette.settled() {
      perform(run)
    }
    holdInputNow()
  }

  /// The palette as it shows now.
  var shownPalette: PaletteState? {
    paletteState(listed: search.directory.listed)
  }

  // What the palette is drawn from, with what is typed.
  private func paletteFacts(listed: [ListedMac], query: String) -> PaletteFacts {
    // As the menus would stand without the palette over the picture.
    let covered = pictureCovered(in: listed, palette: false)
    let menu = menu(covered: covered)
    let mac = visit?.shown?.choiceID
    let visit = visit?.paletteVisit
    return PaletteFacts(
      here: kind.here,
      visit: visit,
      items: visit == nil ? nil : windowItems(covered: covered),
      talks: !covered && canTalk,
      looking: stage == nil ? nil : search.isLooking,
      shortcut: keysChoice.keyboard.shortcut,
      showsKeys: menu.showsKeys,
      recents: preferences.shared.paletteRecents,
      openedApps: mac.flatMap { preferences.shared.openedApps[$0] } ?? [],
      query: query,
      chosen: palette.chosen,
      typing: palette.typing,
      hardwareKeyboard: hardwareKeyboard
    )
  }

  // Whether talking to type would begin once the palette is gone: over a live picture, not in the trackpad's lesson.
  private var canTalk: Bool {
    visit?.shown.map { InputRoute.reaches($0.chrome) } == true && stage?.pane.input.lessonStands == false
  }

  // The run of the row shown with an action, if it runs now.
  private func running(_ action: PaletteAction?) -> PaletteRun? {
    shownPalette.flatMap { PaletteRun(action, among: $0.rows) }
  }

  // A row run as the palette left, once it is gone: only if it still runs now, as it was named when run. The picture
  // has its input back first, so a keyboard a row brings up comes over a live picture, but for a picker, which takes
  // the palette's hold over as it is, so nothing typed between them reaches the Mac.
  private func perform(_ run: PaletteRun) {
    // What the Mac named goes by its answer's number alone, as its name may have changed there since.
    if case .mac(let thing) = run.action {
      open(thing, called: run.title)
      return
    }
    let rows = PalettePresenter.state(paletteFacts(listed: search.directory.listed, query: ""))
      .rows
    guard run.runs(among: rows) else {
      return
    }
    preferences.shared.paletteRecents = PaletteRecents.noting(run.action, in: preferences.shared.paletteRecents)
    switch run.action {
    case .sendFiles, .sendPhotos: break
    default: holdInputNow()
    }
    self.run(run.action)
  }

  /// Opens what the Mac named, in turn with the keys and clicks, notes its app as opened lately there, then shows the
  /// display its window is on, also while another comes on, and has the picture go to the window. The picture has its
  /// input back first, once the visit is in front of the list of Macs.
  ///
  /// - Parameters:
  ///   - thing: What.
  ///   - title: What the person saw it called.
  func open(_ thing: MacThing, called title: String) {
    revealVisit()
    holdInputNow()
    guard let stage, stage.visit.open(thing, called: title, by: stage.pane.input.open) else {
      return
    }
    if let app = stage.visit.named.app(of: thing), let mac = stage.visit.shown?.choiceID {
      preferences.shared.opened(app, on: mac)
    }
    if case .window(let display) = thing.kind {
      if visit?.place?.display != display {
        run(.showDisplay(display))
      }
      goToWindow(thing.number)
    }
  }

  // Runs a row, once the palette is gone.
  private func run(_ action: PaletteAction) {
    switch action {
    case .sendFiles:
      pick(.files)
    case .sendPhotos:
      pick(.photos)
    case .bringCopied:
      revealVisit()
      visit?.bringCopied(heardSince: palette.heardAtOpen)
    case .toggleControl:
      send(.toggleControl)
    case .showDisplay(let id):
      send(.main(.viewer(.showDisplay(id))))
    case .lastWindow:
      visit?.openLast()
    case .fit:
      send(.main(.viewer(.scale(.fit))))
    case .actualSize:
      send(.main(.viewer(.scale(.actual))))
    case .fullScreen:
      send(.main(.toggleFullScreen))
    case .toggleSound:
      send(.main(.viewer(.wantSound(visit?.menu.soundHears ?? true))))
    case .toggleStats:
      send(.main(.viewer(.toggleStats)))
    case .toggleKeys:
      send(.toggleKeys)
    case .toggleKeyboard:
      send(.toggleKeyboard)
    case .talk:
      stage?.keys(.activate(.talk))
    case .customizeKeys:
      send(.customizeKeys)
    case .switchPointing:
      send(.switchPointing)
    case .gestures:
      send(.showGestures)
    case .settings:
      send(.openSettings)
    case .addMac:
      send(.main(.select(.add)))
    case .lookAgain:
      send(.main(.lookAgain))
    case .openAnotherMac:
      send(.goBack)
      keepColumns(.both)
    // Opened as it was named (``perform(_:)``).
    case .mac:
      break
    case .disconnect:
      send(.main(.viewer(.leave)))
    }
  }

  // Opens a picker over the visit, brought back in front first where the list of Macs was over it, as the files go
  // where its pointer is.
  private func pick(_ picker: FilePicker) {
    revealVisit()
    picks?.open(picker)
  }

  // Brings the visit back in front where the list of Macs was over it, so what Echo does to it, as taking control for
  // files or Bring, happens where the person sees it.
  private func revealVisit() {
    if pictureCovered(in: search.directory.listed, palette: false) {
      send(.showVisit)
    }
  }
}
