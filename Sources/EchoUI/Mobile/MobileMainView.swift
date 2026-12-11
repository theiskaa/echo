import SwiftUI

/// The window on iOS: the system's split view, with the Macs in its sidebar and the chosen page or a visit beside them.
/// The picture's card (``PictureCard``) stands under the pages from the start, so its size is known before the first
/// picture comes and doesn't change as the bar shows. In a window that fills its screen a visit has the screen; in a
/// window nothing of the sort is asked, as the system's overlays there include the window's own buttons. A keyboard
/// takes none of the picture's room: the card rises at Fit as the state says.
public struct MobileMainView<Picture: View, Recorder: View>: View {
  let state: MobileMainState
  let send: (MobileEvent) -> Void
  let picture: Picture
  let recorder: Recorder
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.horizontalSizeClass) private var widthClass
  @Environment(\.windowFillsScreen) private var fillsScreen
  @Environment(\.keyboardRoom) private var keyboardRoom
  // The page's width, as the bar measures its words again when they change but not when the page's width does.
  @State private var pageWidth: CGFloat = 0
  // The window's own safe area, measured outside the split view so a sidebar shown over the page doesn't change it,
  // and without the keyboard's room.
  @State private var windowInsets = EdgeInsets()
  // The picture's whole room, as it lays out.
  @State private var wholeRoom = CGSize.zero
  // The keys row's height, as it last laid out.
  @State private var rowHeight: CGFloat?
  // The strip of typed text's height, as it last laid out.
  @State private var stripHeight: CGFloat = 0

  /// Creates the window's content.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - picture: The Mac's picture, shown while the stage has it.
  ///   - recorder: The view that takes the next key typed while Settings waits for a new control shortcut.
  public init(
    state: MobileMainState,
    send: @escaping (MobileEvent) -> Void,
    @ViewBuilder picture: () -> Picture,
    @ViewBuilder recorder: () -> Recorder
  ) {
    self.state = state
    self.send = send
    self.picture = picture()
    self.recorder = recorder()
  }

  /// The view's content.
  public var body: some View {
    NavigationSplitView(
      columnVisibility: Binding(
        get: { state.columns.visibility },
        set: {
          if let made = MobileColumns($0, oneColumn: oneColumn) {
            send(.columns(made))
          }
        }
      ),
      preferredCompactColumn: Binding(get: { state.front.column }, set: { if $0 == .sidebar { send(.goBack) } })
    ) {
      MobileSidebar(state: state, oneColumn: oneColumn, send: send)
    } detail: {
      ZStack {
        // The picture's room reaches the window's sides and bottom whatever stands over them there, so no system bar
        // that shows over the picture moves it, and keeps clear of the screen's curved corners, its camera and the
        // home indicator, which the window's own safe area holds. The keys row is in the room, after the picture to
        // VoiceOver.
        PictureRoomLayout(fits: fitsRoom, keyboard: keyboardReach) {
          PictureCard(state: state.picture, tipDone: { send(.trackpadTipDone) }) {
            picture
          }
          .animation(reduceMotion ? nil : Motion.slide, value: showsRow)
          .opacity(showsPicture ? 1 : 0)
          .accessibilityHidden(!showsPicture)
          keyRow
        }
        .onGeometryChange(for: CGSize.self) { proxy in
          proxy.size
        } action: { size in
          wholeRoom = size
        }
        .overlay(alignment: .bottom) {
          loneStrip
        }
        .padding(cardInsets)
        .ignoresSafeArea(edges: [.horizontal, .bottom])
        stage
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .sheet(isPresented: Binding(get: { state.gestures != nil }, set: { if !$0 { send(.closeGestures) } })) {
        if let gestures = state.gestures {
          GestureList(state: gestures) { send(.closeGestures) }
            .presentationSizing(.form)
        }
      }
      .onChange(of: room, initial: true) { _, room in
        send(.pictureRoom(room))
      }
      .background {
        // Under the keyboard too: its glass shows what stands behind it, which is the window's black otherwise.
        Palette.page
          .ignoresSafeArea()
      }
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.width
      } action: { width in
        pageWidth = width
      }
      .toolbarTitleDisplayMode(.inline)
      // With the editor's role the system's bar keeps its title at the leading side, in any room.
      .toolbarRole(.editor)
      #if os(iOS)
        .toolbarBackground(Palette.page, for: .navigationBar)
        .toolbarBackgroundVisibility(cardRisen ? .visible : .hidden, for: .navigationBar)
      #endif
      .toolbar {
        if let bar = state.bar {
          // The words stand in the title's place and not at the bar's leading side itself: there the bar lays a view
          // as narrow as the view can be, which leaves no name, and puts one too wide for it away with the button.
          // In the title's place they get what they ask for, or the room the bar has free when that is less. The bar
          // measures them again as they change, but not as the page's width does, so they are made again for each
          // width of the page, as when it turns or folds.
          ToolbarItem(placement: .principal) {
            title(bar)
              .id(pageWidth)
          }
          // The Mac's own controls, on their own faces: the system's glass behind them would be a second capsule. A
          // window one column wide has no room for them beside the Mac's name, so they fold into one menu there, which
          // the window's own items close. Where the bar has room, Watch and Control stand before it as one button, and
          // the two and Disconnect are one group of even buttons in one glass capsule, as the system groups its own.
          if let controls = bar.controls, modeSwitch == .button {
            ToolbarItem(placement: .primaryAction) {
              HStack(spacing: ViewerLayout.barButtonGap) {
                HeaderControls(state: controls, pulse: bar.pulse, modeSwitch: modeSwitch) {
                  send(.main($0))
                } more: {
                  if let items = state.windowItems {
                    ViewMenuItems(state: items, send: send)
                  }
                }
                if let leave = bar.leave, !leavesInWords {
                  groupedLeave(leave)
                }
              }
            }
          } else if let controls = bar.controls, modeSwitch == .menu {
            ToolbarItemGroup(placement: .primaryAction) {
              HeaderControls(state: controls, pulse: bar.pulse, modeSwitch: modeSwitch) {
                send(.main($0))
              } more: {
                if let items = state.windowItems {
                  ViewMenuItems(state: items, send: send)
                }
              }
            }
          } else if let controls = bar.controls {
            ToolbarItem(placement: .primaryAction) {
              // At the trailing side of the room the bar gives them, beside Disconnect, whichever of their widths fits.
              HeaderControls(state: controls, pulse: bar.pulse) { send(.main($0)) }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .sharedBackgroundVisibility(.hidden)
            // With no menu bar to hold the window's items, they stand in a View menu of their own after the controls.
            if let items = state.windowItems, items.ownMenu {
              ToolbarItem(placement: .primaryAction) {
                ViewMenu(title: controls.controlsMenu) {
                  ViewMenuItems(state: items, send: send)
                }
              }
            }
          }
          if let leave = bar.leave, bar.controls == nil || modeSwitch != .button || leavesInWords {
            ToolbarItem(placement: .primaryAction) {
              leaveButton(leave)
            }
          }
        }
      }
    }
    // While a picture shows, no keyboard makes room here: iPadOS gives this room for any app's keyboard, another's
    // beside Echo too, and within the split view's page it is counted twice. The keys row stands on Echo's own keyboard
    // alone, by the room the scene says it takes (``EnvironmentValues/keyboardRoom``).
    .ignoresSafeArea(showsPicture ? .keyboard : [], edges: .bottom)
    .background {
      // Measured from inside the room the keyboard is left out of: measured from outside it, a keyboard's room counts
      // as the window's own foot, and the picture's room shrinks for the keyboard.
      Color.clear
        .onGeometryChange(for: EdgeInsets.self) { proxy in
          proxy.safeAreaInsets
        } action: { insets in
          windowInsets = insets
        }
        .ignoresSafeArea(.keyboard)
    }
    // Asked of the system from outside the split view: asked from the page inside it, the status bar stays. Only while
    // the window fills its screen: in a window the system's overlays include the window's own buttons, which stay.
    .persistentSystemOverlays(visitHasScreen ? .hidden : .automatic)
    #if os(iOS)
      .statusBarHidden(visitHasScreen)
      // While controlling, a swipe from the top edge reaches the picture first, as the Mac's menu bar is there; while
      // watching nothing goes to the Mac, and the swipe brings down the iPad's own menu bar. While the room is a
      // trackpad, a thumb near the foot stays on it too, and going home takes a second swipe.
      .defersSystemGestures(on: deferredEdges)
    #endif
    .sheet(isPresented: Binding(get: { state.settings != nil }, set: { if !$0 { send(.closeSettings) } })) {
      if let settings = state.settings {
        MobileSettingsView(state: settings, send: send) {
          recorder
        }
        .presentationSizing(.form)
      }
    }
  }

  // Disconnect, or Cancel before the Mac let this device in: in words where the bar has room, and as the system's close
  // symbol in its round button where it hasn't, still named, shown large and told in words.
  @ViewBuilder private func leaveButton(_ leave: String) -> some View {
    if leavesInWords {
      Button(leave) { send(.main(.viewer(.leave))) }
    } else {
      Button(leave, systemImage: Self.leaveSymbol) { send(.main(.viewer(.leave))) }
        .labelStyle(.iconOnly)
        .help(leave)
        .accessibilityLabel(leave)
        .accessibilityShowsLargeContentViewer()
    }
  }

  // Disconnect, or Cancel, as the last of the group a narrow bar ends with: the close symbol, drawn as the group's
  // other buttons are, still named, shown large and told in words.
  private func groupedLeave(_ leave: String) -> some View {
    Button {
      send(.main(.viewer(.leave)))
    } label: {
      Image(systemName: Self.leaveSymbol)
        .barGlyph()
    }
    .buttonStyle(.plain)
    .help(leave)
    .accessibilityLabel(leave)
    .accessibilityShowsLargeContentViewer()
  }

  // Whether the bar has room to say Disconnect in words.
  private var leavesInWords: Bool {
    pageWidth >= ViewerLayout.leaveInWords
  }

  // Disconnect's symbol where the bar has no room for its words.
  private static var leaveSymbol: String {
    "xmark"
  }

  private var modeSwitch: ModeSwitch {
    ViewerLayout.modeSwitch(width: pageWidth, oneColumn: oneColumn)
  }

  @ViewBuilder private var stage: some View {
    switch state.stage {
    case .mac(let page, let naming, let away):
      PageScroll {
        macPage(page, naming: naming, away: away)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .add(let page):
      PageScroll(alignment: .top) {
        AddMacPage(page: page, send: send)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .connecting(let message):
      PageScroll {
        ConnectingPage(message: message) { send(.main(.viewer($0))) }
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .message(let message):
      PageScroll {
        ViewerMessageView(message: message, ground: Palette.page) { send(.main(.viewer($0))) }
      }
    case .picture, .ground:
      EmptyView()
    }
  }

  // The bar's words: whole where the bar gives them the room they take, and where it gives less, sharing it by their
  // own rule (``HeaderTitle``), from the leading edge so the name stands where it does on every page. Given exactly
  // the room they take, the two in their stack alone can still cut the state: the stack offers the state half the
  // room first where its words are a little shorter than the name, as its dot and gap don't shrink. Beside Watch ·
  // Control the name always stands over the state: asked for on one line, the bar gives them their room before the
  // switch and leaves the switch out.
  private func title(_ bar: HeaderState) -> some View {
    HStack(spacing: MainLayout.headerGap) {
      // Where the Mac stands changes softly, as between Watching and Controlling: the words before and after
      // cross-fade.
      ZStack(alignment: .leading) {
        ViewThatFits(in: .horizontal) {
          HeaderTitle(header: bar, stacked: modeSwitch == .button)
            .fixedSize()
          HeaderTitle(header: bar, stacked: modeSwitch == .button)
        }
        .id(bar.status)
        .transition(.opacity)
      }
      .animation(reduceMotion ? Motion.reduced : Motion.modeChange, value: bar.status)
      if let saving = bar.saving {
        savingMark(saving)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  // The mark that says the device saves, after the bar's words, a button of its own beside their one header; its card
  // opens from it while the state has one, on the page's ground, in a popover, which a room too narrow for one shows as
  // a sheet half the screen's height. Esc on a keyboard closes it, as a tap outside it does.
  private func savingMark(_ saving: SavingMarkState) -> some View {
    SavingMark(state: saving) { send(.openSaving) }
      .popover(isPresented: Binding(get: { state.savingCard != nil }, set: { if !$0 { send(.closeSaving) } })) {
        if let card = state.savingCard {
          SavingCard(state: card, set: { send(.saveEnergy($0)) }, close: { send(.closeSaving) })
            .presentationBackground(Palette.page)
            #if os(iOS)
              .presentationDetents([.medium, .large])
            #endif
        }
      }
  }

  // The keys row, as wide as the picture's room, whose layout stands it across the room's foot, with the strip of typed
  // text above it, under the row's tip and More's tray. Its height is its own, measured as it lays out.
  @ViewBuilder private var keyRow: some View {
    if let keys = state.keys {
      KeyRow(state: keys, send: { send(.keys($0)) }, strip: strip)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          rowHeight = height
        }
        .transition(KeyRowEntrance.rising(reduceMotion: reduceMotion))
    }
  }

  // The strip of typed text while it shows, measured for the picture's room.
  private var strip: (some View)? {
    state.strip.map { strip in
      TypingStrip(state: strip) { send(.strip($0)) }
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          stripHeight = height
        }
    }
  }

  // The strip of typed text with no keys row to stand on, as with Never: as far above Echo's own keyboard, or the
  // room's foot, as it stands above the row.
  @ViewBuilder private var loneStrip: some View {
    if !showsRow, let strip {
      strip
        .padding(.bottom, keyboardReach + KeyRowLayout.lift)
    }
  }

  // How much of the room over the row the strip takes while it shows, with the lift under it.
  private var stripRoom: CGFloat {
    state.strip == nil ? .zero : stripHeight + KeyRowLayout.lift
  }

  // A Mac's page with what iOS adds in its two slots. The name's field is as wide as the page once text is at an
  // accessibility size, where a name is cut in less.
  private func macPage(_ page: MacPageState, naming: NameFieldState?, away: AwayNoteState?) -> some View {
    MacPage(
      page: page,
      send: { send(.main($0)) },
      above: {
        if let naming {
          NameField(field: naming, send: send)
            .frame(maxWidth: textSize.isAccessibilitySize ? nil : MainLayout.nameField)
        }
      },
      below: {
        if let away {
          FormGroup(look: .page) {
            NoteRow(text: away.text, action: FormAction(title: away.addByName) { send(.main(.select(.add))) })
          }
          .padding(.top, Spacing.s)
        }
      }
    )
  }

  // The card's room from the window's sides and bottom: its inset, or the window's safe area where that is more.
  private var cardInsets: EdgeInsets {
    EdgeInsets(
      top: 0,
      leading: max(WindowChrome.cardInset, windowInsets.leading),
      bottom: max(WindowChrome.cardInset, windowInsets.bottom),
      trailing: max(WindowChrome.cardInset, windowInsets.trailing)
    )
  }

  // How far up from the foot of the picture's room Echo's own keyboard reaches, while it is up, with the gap the keys
  // row keeps over a full one.
  private var keyboardReach: CGFloat {
    max(.zero, keyboardRoom - cardInsets.bottom) + MainLayout.rowGap(over: keyboardRoom, row: showsRow)
  }

  // The picture's room and what stands at its foot, as they lay out: what the window tells of them.
  private var room: PictureRoom {
    PictureRoom(
      whole: wholeRoom,
      row: showsRow ? rowHeight : nil,
      keyboard: keyboardReach,
      strip: stripRoom
    )
  }

  // Whether the picture fits its room, which then ends above the keys row; at 100% it scrolls in the whole room.
  private var fitsRoom: Bool {
    state.picture?.chrome.scale != .actual
  }

  private var showsRow: Bool {
    state.keys != nil
  }

  // Whether the picture's card has risen, its top under the bar.
  private var cardRisen: Bool {
    (state.picture?.lift ?? .zero) > .zero
  }

  private var showsPicture: Bool {
    state.stage == .picture
  }

  // Whether a visit's picture is in sight in a window that fills its screen: the status bar and the home indicator give
  // way to it then, and only then, and the system's gestures from the top edge too while the person controls the Mac.
  private var visitHasScreen: Bool {
    state.visitInSight(oneColumn: oneColumn) && fillsScreen
  }

  // The edges whose system gestures wait for a second swipe: the top while the person controls a Mac on the whole
  // screen, and the foot too while the room is a trackpad.
  private var deferredEdges: Edge.Set {
    guard visitHasScreen, state.controlInSight(oneColumn: oneColumn) else {
      return []
    }
    return state.picture?.deck == true ? [.top, .bottom] : .top
  }

  // The split view's own measure: one column wide, it shows the list or the page.
  private var oneColumn: Bool {
    widthClass == .compact
  }
}

#if DEBUG
  #Preview("Every state") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileMains, id: \.name) { sample in
          MobileMainView(state: sample.state) { _ in
          } picture: {
            PreviewStates.mobileStandIn
          } recorder: {
            EmptyView()
          }
          .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
  }

  #Preview("Every state, dark") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileMains, id: \.name) { sample in
          MobileMainView(state: sample.state) { _ in
          } picture: {
            PreviewStates.mobileStandIn
          } recorder: {
            EmptyView()
          }
          .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
    .preferredColorScheme(.dark)
  }
#endif
