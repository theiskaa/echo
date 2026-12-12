#if DEBUG
  import SwiftUI

  /// One of the window's sample states on iOS by its name, drawn as the window draws it, with a stand-in for the Mac's
  /// picture. A debug build launched to show a state draws this in place of the app, so every state can be looked at on
  /// a device with no Mac to open. Of what the person does it answers a few things itself, so they can be tried.
  /// Choosing a row, or the plus, puts the sample's page in front and going back puts the list there, as in a window
  /// one column wide; a row that opens its Mac puts the page that connects to it there instead, and Show the visit.
  /// The system's sidebar button shows the list or puts it away. A paired Mac's row, held, shows its menu, whose
  /// Rename… opens the sample's editor by the row, and Rename… at the foot of a Mac's page opens it there. Scan Code
  /// opens the scan sheet over the page for adding a Mac, Cancel puts it away, and Change opens Settings on General.
  /// The gear shows Settings, its rows open their pages, an editor's Save and Cancel put it away, and its close button
  /// takes it away.
  /// More on the keys row opens or closes its tray, and the paste tip's button takes the tip away. Hide Keys and Show
  /// Keys, in the bar's menu of a window one column wide, take the sample's keys row away and bring it back. The saving
  /// mark opens its card, whose switch turns, as Settings' Save Energy does, and a tap away closes it. Everything else
  /// goes nowhere. Drawn narrower than the window, or one column wide, it stands for a narrower window, approximately:
  /// it is narrowed inside the window it is in. Given a live stage, it stands that over the stand-in, so what fingers
  /// do on the picture can be looked at too, tells it the picture's room as the window does, and takes its scale, the
  /// picture having the whole room at 100% as the window gives it. Its samples are drawn for the device given, as the
  /// window there draws them: its sentences name it, and its bar's View menu holds what that device's menu bar would.
  /// The card of the Mac open on a sample's home holds the stand-in small, or the live stage's own still of its
  /// picture where a front end gives one, which is told as the card comes in sight and goes.
  public struct MobileGallery<Stage: View, Live: View>: View {
    let name: String
    // A live stage over the stand-in, as a front end gives one; nil for the stand-in alone.
    private let stage: Stage?
    // The live stage's still of its picture, for the home's card; nil for the stand-in.
    private let live: Live?
    // Receives whether the home's card of the open Mac is in sight, for a live stage's still.
    private let sight: (Bool) -> Void
    // Receives the picture's room as the window measures it, for a live stage.
    private let room: (PictureRoom) -> Void
    // Asks the live stage for Fit or 100%, as the bar's menu does.
    private let ask: (ViewerScale) -> Void
    // How wide it is drawn; nil for the window's width.
    private let width: CGFloat?
    // Whether it is drawn one column wide.
    private let compact: Bool
    // The Mac's screen as one colour; nil for the sample's own picture.
    private let screen: Color?
    // The device it is drawn for.
    private let device: SampleDevice
    // The live stage's scale: at 100% the picture has the whole room.
    private let scale: ViewerScale
    // The shape the sample's picture takes at Fit.
    private let fitShape: CGSize?
    @Environment(\.horizontalSizeClass) private var windowSizeClass
    // The sample as it stands now, or nil when no sample has the name.
    @State private var state: MobileMainState?
    // What the gear shows: the sample's own Settings, or the usual one when the sample has none.
    private let settings: MobileSettingsState
    // The sample's keys row, which Show Keys brings back.
    private let keys: KeyRowState?
    // What the saving mark opens: the sample's own card, or the usual one for its mark.
    private let savingCard: SavingCardState
    // The editor of a Mac's name and icon, as the sample's row and page open it.
    private let rowEditor: MacEditorState?

    /// The names of the samples it can show.
    static var names: [String] {
      PreviewStates.mobileMains.map(\.name)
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
    ///   - stage: A live stage to stand over the stand-in; nil for none.
    ///   - live: The live stage's still of its picture, for the home's card; nil for the stand-in.
    ///   - sight: Receives whether the home's card of the open Mac is in sight, for a live stage's still.
    ///   - scale: The live stage's scale.
    ///   - ask: Receives Fit or 100% as the bar's menu asks for it, for a live stage.
    ///   - room: Receives the picture's room as the window measures it, for a live stage.
    public init(
      name: String,
      device: SampleDevice = .iPad,
      width: CGFloat? = nil,
      compact: Bool = false,
      screen: Color? = nil,
      shape: CGSize? = nil,
      typing: Bool = false,
      stage: Stage?,
      live: Live?,
      sight: @escaping (Bool) -> Void = { _ in },
      scale: ViewerScale = .fit,
      ask: @escaping (ViewerScale) -> Void = { _ in },
      room: @escaping (PictureRoom) -> Void = { _ in }
    ) {
      self.name = name
      self.device = device
      self.stage = stage
      self.live = live
      self.sight = sight
      self.scale = scale
      self.ask = ask
      self.room = room
      self.width = width
      self.compact = compact
      self.screen = screen
      // Everything of the samples it shows, made for the device.
      let made = SampleDevice.$current.withValue(device) {
        let sample = PreviewStates.mobileMains.first { $0.name == name }?
          .state
        return (
          sample: sample,
          settings: sample?.settings ?? PreviewStates.mobileSettings,
          savingCard: sample?.savingCard ?? PreviewStates.savingCard(for: sample?.bar?.saving),
          rowEditor: PreviewStates.mobileRowEditing.home.editor
        )
      }
      var sample = made.sample
      if let shape, sample?.picture?.shape != nil {
        sample?.picture?.shape = shape
      }
      if typing, let row = sample?.keys {
        sample?.keys = PreviewStates.keyRowTyping(row)
      }
      fitShape = sample?.picture?.shape
      _state = State(initialValue: sample)
      settings = made.settings
      keys = sample?.keys
      savingCard = made.savingCard
      rowEditor = made.rowEditor
    }

    /// The view's content.
    public var body: some View {
      sample
        // The arrow going, which only the lit sample has.
        .environment(name == PreviewStates.litKeys ? PreviewStates.keyRowLitBeat : nil)
        .frame(width: width)
        .environment(\.horizontalSizeClass, sizeClass)
    }

    // One column wide when asked; a narrower window has room for two; otherwise the window's own.
    private var sizeClass: UserInterfaceSizeClass? {
      if compact {
        return .compact
      }
      return width == nil ? windowSizeClass : .regular
    }

    @ViewBuilder private var sample: some View {
      if let state {
        MobileMainView(state: scaled(state), send: answer) {
          ZStack {
            standIn
              .modifier(SampleStandIn(onStage: stage != nil, controlling: state.picture?.chrome.mode == .controlling))
            stage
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

    private func answer(_ event: MobileEvent) {
      switch event {
      case .main(.select):
        state?.front = .page
      case .main(.open):
        opens()
      case .showVisit:
        state?.front = .page
        state?.columns = .page
      case .goBack:
        state?.front = .list
      case .columns(let columns):
        state?.columns = columns
      case .openSettings:
        state?.settings = settings
      case .deviceName:
        state?.settings = settings
        state?.settings?.path = [.section(.general)]
      case .closeSettings:
        state?.settings = nil
      case .settingsPath(let path):
        state?.settings?.path = path
      case .main(.edit(let target, .onRow)):
        state?.home.editor = rowEditor
        state?.home.editor?.target = target
      case .main(.edit(_, .onPage)):
        var editor = rowEditor
        editor?.place = .onPage
        pageEditor(editor)
      case .main(.editor(.save)), .main(.editor(.cancel)):
        pageEditor(nil)
      case .settings(.editor(.save)), .settings(.editor(.cancel)):
        state?.home.editor = nil
        state?.settings?.macs.editor = nil
        state?.settings?.closesOnEscape = true
      case .keys(.press(.more)):
        state?.keys?.trayOpen.toggle()
        if let more = state?.keys?.caps.firstIndex(where: { $0.key == .more }) {
          state?.keys?.caps[more].isOn = state?.keys?.trayOpen == true
        }
      case .keys(.openSystemSettings):
        state?.keys?.tip = nil
      case .toggleKeys:
        state?.keys = state?.keys == nil ? keys : nil
        state?.windowItems?.keys = state?.keys == nil ? PreviewStates.showKeys : PreviewStates.hideKeys
      case .main(.viewer(.control)):
        switchMode { PreviewStates.mobileControlling }
      case .main(.viewer(.watch)):
        switchMode { PreviewStates.mobileWatching }
      case .pictureRoom(let measured):
        room(measured)
      case .cardInSight(let inSight):
        sight(inSight)
      case .main(.viewer(.scale(let scale))):
        ask(scale)
      case .closeGestures:
        state?.gestures = nil
      case .scan(.open):
        state?.scan = SampleDevice.$current.withValue(device) { PreviewStates.scanSheet }
      case .scan(.cancel):
        state?.scan = nil
      case .trackpadTipDone:
        state?.picture?.trackpadTip = nil
      case .openSaving:
        state?.savingCard = savingCard
      case .closeSaving:
        state?.savingCard = nil
      case .saveEnergy(let on):
        state?.savingCard?.saveEnergy.isOn = on
        state?.settings?.picture.saveEnergy?.isOn = on
      default:
        break
      }
    }

    // The sample at the live stage's scale, read as the window draws, so a change of scale moves the card in the same
    // update and with its animation: at 100% the picture has the whole room.
    private func scaled(_ state: MobileMainState) -> MobileMainState {
      var scaled = state
      scaled.picture?.chrome.scale = scale
      scaled.picture?.shape = scale == .fit ? fitShape : nil
      return scaled
    }

    // Watch or Control chosen on a sample showing a picture: its bar, picture and keys row become the other's, as a
    // visit's do, so the switch can be watched.
    private func switchMode(to other: () -> MobileMainState) {
      let made = SampleDevice.$current.withValue(device, operation: other)
      guard state?.picture != nil, let picture = made.picture else {
        return
      }
      state?.bar = made.bar
      state?.picture?.chrome = picture.chrome
      state?.picture?.showsControlNote = picture.showsControlNote
      state?.keys = made.keys
    }

    // A Mac opened from its row or its page: the page that connects to it comes in front, under the visit's bar.
    private func opens() {
      let connecting = SampleDevice.$current.withValue(device) {
        PreviewStates.mobileConnecting(PreviewStates.connecting)
      }
      state?.stage = connecting.stage
      state?.bar = connecting.bar
      state?.front = .page
    }

    // The sample's Mac page with the editor on it for its Mac, or with none.
    private func pageEditor(_ editor: MacEditorState?) {
      guard case .mac(var shown) = state?.stage else {
        return
      }
      shown.page.editor = editor
      shown.page.editor?.target = .mac(shown.page.id)
      state?.stage = .mac(shown)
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
