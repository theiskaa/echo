#if DEBUG
  import SwiftUI

  /// One of the window's sample states on iOS by its name, drawn as the window draws it, with a stand-in for the Mac's
  /// picture. A debug build launched to show a state draws this in place of the app, so every state can be looked at on
  /// a device with no Mac to open. Of what the person does it answers a few things itself, so they can be tried.
  /// Choosing a row, or the plus, puts the sample's page in front and going back puts the list there, as in a window
  /// one column wide; a row that opens its Mac puts the page that connects to it there instead, as Try Again does, and
  /// Show the visit. The sample whose connecting fails says so a moment after it shows. The system's sidebar button
  /// shows the list or puts it away. A paired Mac's row, held, shows its menu, whose Rename… opens the sample's editor
  /// by the row, and Rename at the foot of a Mac's page opens it there. Scanning opens the scan sheet over the page for
  /// adding a Mac, its ✕ puts it away, and this device's name there opens Settings with the editor of that name by its
  /// card, as the card's Edit… does. The gear shows Settings, its rows open their pages, an editor's Save and Cancel
  /// put it away, and its close button takes it away. More on the keys row opens or closes its tray, and the paste
  /// tip's button takes the tip away. Hide Keys and Show Keys, in the bar's menu, take the
  /// sample's keys row away and bring it back. The saving mark opens its card, whose switch turns, as Settings' Save
  /// Energy does, and a tap away closes it. Customize Keys arranges the keys where a front end gives a row to arrange.
  /// Everything else goes nowhere. Drawn narrower than the window, or one column
  /// wide, it stands for a narrower window, approximately: it is narrowed inside the window it is in. Given a live
  /// stage, it stands that in the stand-in's place, so what fingers do on the picture can be looked at too, tells it
  /// the picture's room as the window does, and takes its scale, the picture having all the room above the keys row at
  /// 100% as the window gives it. Its samples are drawn for the device given, as the window there draws them: its
  /// sentences name it, and its bar's View menu holds what that device's menu bar would. The card of the Mac open on a
  /// sample's home holds the stand-in small, or the live stage's own still of its picture where a front end gives one,
  /// which is told as the card comes in sight and goes.
  public struct MobileGallery<Stage: View, Live: View>: View {
    let name: String
    // What it does by itself, one after another, by the names of ``SampleAct``.
    private let acts: [SampleAct]
    // A live stage in the stand-in's place, as a front end gives one; nil for the stand-in.
    private let stage: Stage?
    // The live stage's still of its picture, for the home's card; nil for the stand-in.
    private let live: Live?
    // Receives whether the home's card of the open Mac is in sight, for a live stage's still.
    private let sight: (Bool) -> Void
    // Receives the picture's room as the window measures it, for a live stage.
    private let room: (PictureRoom) -> Void
    // Asks the live stage for Fit or 100%, as the bar's menu does.
    private let ask: (ViewerScale) -> Void
    // Tells the live stage the mode Watch or Control switched the sample to, in the switch's own transaction.
    private let mode: (ViewerMode) -> Void
    // Brings the live stage's keyboard or puts it away, as the keys row's Keyboard key does.
    private let keyboard: () -> Void
    // Told what the keys row does, so a sample's keys can be watched.
    private let keys: (KeyRowEvent) -> Void
    // Customize Keys for a row that can be arranged, as a front end gives one; nil for the sample's own.
    private let editors: [KeysPlace: KeyRowEditorState]
    // Arranges that row, as Customize Keys asks.
    private let edit: (KeyRowEditorEvent, KeysPlace) -> Void
    // How wide it is drawn; nil for the window's width.
    private let width: CGFloat?
    // Whether it is drawn one column wide.
    private let compact: Bool
    // The Mac's screen as one colour; nil for the sample's own picture.
    private let screen: Color?
    // The live stage's scale: at 100% the picture has all the room above the keys row.
    private let scale: ViewerScale
    // Whether the live stage's zoom is neither Fit nor 100%.
    private let between: Bool
    // How tall the live stage shows its picture while zoomed past Fit; nil at Fit.
    private let shownHeight: CGFloat?
    // How far past Fit the live stage zooms while its trackpad stays under the picture.
    private let zoomedPad: ZoomedPad?
    // Whether a zoom past Fit moves the live stage's picture now.
    private let zoomMoves: Bool
    // What the live stage's trackpad shows: whether its room is one, its lesson, its places and its words; nil for
    // the sample's own.
    private let pad: (room: Bool, lesson: TrackpadLessonState?, places: PadPlacesState, note: String?)?
    // How far the live stage's card rises at Fit, clear of a keyboard; nil for the sample's own.
    private let lift: CGFloat?
    // Skips the live stage's lesson.
    private let skip: () -> Void
    @Environment(\.horizontalSizeClass) private var windowSizeClass
    // The pictures of the Mac's windows, which only the samples of their card have.
    @State private var windows: WindowPictures
    // The sample as it stands now, which answers what the person does (``MobileSample``), or nil when no sample has
    // the name.
    @State private var sample: MobileSample?

    /// The names of the samples it can show.
    static var names: [String] {
      PreviewStates.mobileMains.map(\.name)
    }

    /// Whether the sample by `name` only watches its Mac, so a live stage stood over it watches too and its ring,
    /// card and bar agree.
    ///
    /// - Parameter name: The sample's name.
    /// - Returns: Whether it watches; false for a sample with no visit, or none by that name.
    public static func watches(_ name: String) -> Bool {
      let found = PreviewStates.mobileMains.first { $0.name == name }
      return found?.state.picture?.chrome.mode == .watching
    }

    /// Creates the gallery.
    ///
    /// - Parameters:
    ///   - name: The name of the sample to show.
    ///   - device: The device to draw it for.
    ///   - width: How wide to draw it, in points; nil for the window's width.
    ///   - compact: Whether to draw it one column wide.
    ///   - screen: The Mac's screen as one colour, as all white or all black; nil for the sample's own picture.
    ///   - shape: The size of a Mac's screen whose shape the sample's picture takes at Fit; nil for the sample's own.
    ///   - typing: Whether Echo's keyboard is up over it, which the keys row's Keyboard key then puts away.
    ///   - acts: What the sample does by itself, one after another, by the names of ``SampleAct``.
    ///   - stage: A live stage to stand in the stand-in's place; nil for none.
    ///   - live: The live stage's still of its picture, for the home's card; nil for the stand-in.
    ///   - sight: Receives whether the home's card of the open Mac is in sight, for a live stage's still.
    ///   - scale: The live stage's scale.
    ///   - between: Whether the live stage's zoom is neither Fit nor 100%, so the bar shows neither chosen.
    ///   - shownHeight: How tall the live stage shows its picture while zoomed past Fit; nil at Fit.
    ///   - zoomedPad: How far past Fit the live stage zooms while its trackpad stays under the picture; nil otherwise.
    ///   - zoomMoves: Whether a zoom past Fit moves the live stage's picture now, by fingers or as it settles.
    ///   - pad: What the live stage's trackpad shows: whether its room is one, its lesson, its places and its words;
    ///     nil for the sample's own.
    ///   - lift: How far the live stage's card rises at Fit, clear of a keyboard; nil for the sample's own.
    ///   - skip: Skips the live stage's lesson.
    ///   - ask: Receives Fit or 100% as the bar's menu asks for it, for a live stage.
    ///   - keyboard: Brings the live stage's keyboard or puts it away, as the keys row's Keyboard key asks.
    ///   - keys: Told what the keys row does, so a sample's keys can be watched.
    ///   - editors: Customize Keys for keys that can be arranged, on the row and at full screen's sides; none for the
    ///     sample's own, which can't.
    ///   - edit: Arranges those keys, as Customize Keys asks.
    ///   - mode: Receives the mode Watch or Control switched the sample to, for a live stage.
    ///   - room: Receives the picture's room as the window measures it, for a live stage.
    public init(
      name: String,
      device: SampleDevice = .iPad,
      width: CGFloat? = nil,
      compact: Bool = false,
      screen: Color? = nil,
      shape: CGSize? = nil,
      typing: Bool = false,
      acts: [String] = [],
      stage: Stage?,
      live: Live?,
      sight: @escaping (Bool) -> Void = { _ in },
      scale: ViewerScale = .fit,
      between: Bool = false,
      shownHeight: CGFloat? = nil,
      zoomedPad: ZoomedPad? = nil,
      zoomMoves: Bool = false,
      pad: (room: Bool, lesson: TrackpadLessonState?, places: PadPlacesState, note: String?)? = nil,
      lift: CGFloat? = nil,
      skip: @escaping () -> Void = {},
      ask: @escaping (ViewerScale) -> Void = { _ in },
      keyboard: @escaping () -> Void = {},
      keys: @escaping (KeyRowEvent) -> Void = { _ in },
      editors: [KeysPlace: KeyRowEditorState] = [:],
      edit: @escaping (KeyRowEditorEvent, KeysPlace) -> Void = { _, _ in },
      mode: @escaping (ViewerMode) -> Void = { _ in },
      room: @escaping (PictureRoom) -> Void = { _ in }
    ) {
      self.name = name
      self.acts = acts.compactMap(SampleAct.init)
      self.stage = stage
      self.live = live
      self.sight = sight
      self.scale = scale
      self.between = between
      self.shownHeight = shownHeight
      self.zoomedPad = zoomedPad
      self.zoomMoves = zoomMoves
      self.pad = pad
      self.lift = lift
      self.skip = skip
      self.ask = ask
      self.mode = mode
      self.keyboard = keyboard
      self.keys = keys
      self.editors = editors
      self.edit = edit
      self.room = room
      self.width = width
      self.compact = compact
      self.screen = screen
      let sample = MobileSample(name: name, device: device, shape: shape, typing: typing)
      let holdsWindows = sample?.state.keys?.windows != nil
      _windows = State(initialValue: holdsWindows ? PreviewStates.windowPictures : WindowPictures())
      _sample = State(initialValue: sample)
    }

    /// The view's content.
    public var body: some View {
      window
        // The arrow going, which only the lit and held samples have, and the joystick held, which only the held has.
        .environment(PreviewStates.keyRowBeat(for: name))
        .environment(PreviewStates.talkBeat)
        .environment(windows)
        .environment(\.arrowsHeld, name == PreviewStates.heldKeys)
        .frame(width: width)
        .environment(\.horizontalSizeClass, sizeClass)
        // A sample whose connecting fails does so a moment after connecting shows, each time it shows.
        .task(id: sample?.failsSoon) {
          guard sample?.failsSoon == true, (try? await Task.sleep(for: PreviewStates.connectingLasts)) != nil else {
            return
          }
          sample?.connectingFailed()
        }
        .task {
          for act in acts {
            guard (try? await Task.sleep(for: SampleAct.every)) != nil else {
              return
            }
            answer(act.event)
          }
        }
        .task(id: sample?.arrivesSoon) {
          guard sample?.arrivesSoon == true, (try? await Task.sleep(for: PreviewStates.arrivesAfter)) != nil else {
            return
          }
          sample?.arrives()
        }
    }

    // One column wide when asked; a narrower window has room for two; otherwise the window's own.
    private var sizeClass: UserInterfaceSizeClass? {
      if compact {
        return .compact
      }
      return width == nil ? windowSizeClass : .regular
    }

    @ViewBuilder private var window: some View {
      if let sample {
        MobileMainView(
          state: sample.drawn(
            at: scale,
            between: between,
            shownHeight: shownHeight,
            zoomedPad: zoomedPad,
            zoomMoves: zoomMoves,
            pad: pad,
            lift: lift,
            editors: editors
          ),
          send: answer
        ) {
          // A live stage draws its own picture and its card round only what it shows, as in the product: a stand-in
          // under it would show past that, as under the keys row while a zoom gives the picture the room.
          if let stage {
            stage
          } else {
            standIn
              .modifier(SampleStandIn(controlling: sample.controlling, padUnder: sample.padUnder, fills: sample.fills))
          }
        } recorder: {
          EmptyView()
        } camera: {
          ScanStandIn()
        } live: {
          if let live {
            live
          } else {
            standIn
          }
        }
      } else {
        Text(verbatim: "No sample is named \(name). The samples: \(Self.names.joined(separator: ", ")).")
          .font(Typography.body)
          .foregroundStyle(.secondary)
          .padding(Spacing.xl)
      }
    }

    // The Mac's screen as the sample has it: one colour where the launch asks, else the samples' own picture.
    @ViewBuilder private var standIn: some View {
      if let screen {
        screen
      } else {
        PreviewStates.wallpaper
      }
    }

    // What a live stage is told, it is told; everything else the sample answers itself.
    private func answer(_ event: MobileEvent) {
      switch event {
      case .pictureRoom(let measured):
        room(measured)
      case .cardInSight(let inSight):
        sight(inSight)
      case .main(.viewer(.scale(let scale))):
        ask(scale)
      case .main(.viewer(.control)), .main(.viewer(.watch)), .takeOnPad:
        // Published as a visit's switch is, in one transaction, which the live stage's ring follows too.
        withAnimation(Motion.modeSwitch) {
          sample?.answer(event)
          if let chosen = sample?.state.picture?.chrome.mode {
            mode(chosen)
          }
        }
      case .palette(.wantsIcon(let thing)):
        sample?.show(PreviewStates.appIcon(for: thing), for: thing)
      case .skipLesson:
        skip()
      case .keyEditor(let change, let place):
        edit(change, place)
      case .keys(.windows(.sees(let window, _, _))):
        sample?.show(PreviewStates.appIcon(for: MacThing(kind: .app, ask: 1, number: window)), of: window)
      case .keys(let key):
        keys(key)
        if key == .press(.keyboard) || key == .activate(.keyboard) {
          keyboard()
        }
        sample?.answer(event)
      default:
        sample?.answer(event)
      }
    }
  }

  #Preview("Watching") {
    MobileGallery<EmptyView, EmptyView>(name: "watching", stage: nil, live: nil)
      .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
  }

  #Preview("A name no sample has, dark") {
    MobileGallery<EmptyView, EmptyView>(name: "nothing", stage: nil, live: nil)
      .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
      .preferredColorScheme(.dark)
  }
#endif
