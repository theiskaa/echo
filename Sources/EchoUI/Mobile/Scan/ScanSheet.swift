import SwiftUI

/// The sheet for adding a Mac on iOS. Where the device can scan it shows a bar with its title and the round ✕ that
/// closes it, how to scan, or for a moment what was wrong with the last read, the camera, with corners that say where
/// the code goes, and Type Its Name Instead, and it stands exactly as tall as those
/// (``ScanLayout/fittedHeight(bar:content:least:foot:)``). Type Its Name Instead puts the camera away and shows the
/// field for a Mac's name in its place, ready to type in, the sheet's height following on the same spring; asked for
/// from the page of a Mac out of reach, the sheet goes up with the field alone. Where the camera can't scan, or where
/// the person asked for the other ways, it shows every other way to add a Mac at the whole height, as the page for
/// adding a Mac has them: the Macs found nearby, a Mac by its name or its code, with why the camera can't scan where it
/// can't, and where to get Echo for the Mac. Scanning a Mac's code from there turns the sheet to the camera, its height
/// following the same way. In a compact width, as on a phone, it is a sheet from the foot; in a regular width, as on an
/// iPad or an unfolded iPhone Duo, the system makes it a form in the middle, as tall as what it shows. A swipe down
/// puts it away as the ✕ does, and the camera stops. After a read that opens a visit the sheet stays, so the person
/// keeps looking where they scanned: the camera gives way to a tick in a green ring at the sheet's top, over the Mac's
/// name, and a card rises from the foot that says where the visit stands, with Cancel, the sheet's one way out then. It
/// is generic over the camera's view, as ``MobileMainView`` is over the picture: the camera is the front end's. Its bar
/// is the one Help › Gestures' sheet has. On a folded iPhone Duo only the bar keeps clear of the clock at the side
/// (``ScanLayout/takesWholeWidth(text:isLow:)``). Its words keep one colour in either appearance.
struct ScanSheet<Camera: View>: View {
  let state: ScanSheetState
  /// Whether it is a sheet from the foot, as in a window of a compact width, rather than the system's form.
  let rises: Bool
  let send: (MobileEvent) -> Void
  let camera: Camera
  // When the height it left goes, and when the field for a Mac's name takes the keyboard.
  private let timing = ScanSheetTiming()
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.verticalSizeClass) private var heightClass
  @Environment(\.dynamicTypeSize) private var textSize
  // The height it stands at, the whole height or as tall as what it shows, as last measured, and those it is leaving:
  // the sheet moves between two heights it has, where a height it no longer has would leave it at once.
  @State private var height: PresentationDetent
  @State private var left: Set<PresentationDetent> = []
  // The heights of its bar, of the camera and what stands with it, of the field for a Mac's name, and of the room the
  // system keeps at its foot, as last measured.
  @State private var bar: CGFloat = .zero
  @State private var scanner: CGFloat = .zero
  @State private var name: CGFloat = .zero
  @State private var foot: CGFloat = .zero
  @ScaledMetric private var stepWidth = ScanLayout.stepWidth
  // How many times the person chose to type a Mac's name, as the field for it has been told: it takes the keyboard
  // once the sheet has gone to its height, since a sheet's height changes at once while the keyboard is up; a sheet
  // that goes up with the field alone brings the keyboard up with it.
  @State private var nameAsked: Int

  init(
    state: ScanSheetState,
    rises: Bool,
    send: @escaping (MobileEvent) -> Void,
    @ViewBuilder camera: () -> Camera
  ) {
    self.state = state
    self.rises = rises
    self.send = send
    self.camera = camera()
    let first = PresentationDetent.height(state.showsName ? ScanLayout.firstNameHeight : ScanLayout.firstHeight)
    _height = State(initialValue: state.showsOtherWays ? .large : first)
    _nameAsked = State(initialValue: state.showsName ? state.nameAsks : 0)
  }

  var body: some View {
    VStack(spacing: .zero) {
      sheetBar
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { measured in
          bar = measured
          fit()
        }
      fitted
        // Over what the sheet fits, so its own height is never what the sheet fits as it goes, and on the sheet's
        // ground, so nothing under it shows through.
        .overlay {
          if state.showsOtherWays {
            otherWays
              .background(Colors.page)
              .transition(covering)
          }
        }
    }
    .frame(maxHeight: .infinity, alignment: .top)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.safeAreaInsets.bottom
    } action: { measured in
      foot = measured
      fit()
    }
    .animation(reduceMotion ? Motion.reduced : Motion.slide, value: [state.showsOtherWays, state.showsName])
    .onChange(of: [state.showsOtherWays, state.showsName]) {
      fit()
    }
    // Once the move is over the height it left goes, so there is one height to stand at.
    .task(id: height) {
      if await timing.letsGoOfLeftHeight() {
        left = []
      }
    }
    // The field for a Mac's name takes the keyboard once the sheet has moved to fit it.
    .task(id: state.nameAsks) {
      if let asks = await timing.nameAsks(state.nameAsks, typesName: state.showsName) {
        nameAsked = asks
      }
    }
    .overlay(alignment: .bottom) {
      if let wait = state.wait {
        ScanWaitCard(wait: wait) {
          send(.scan(.cancel))
        }
        .transition(rising)
      }
    }
    .background(Colors.page)
    // Its words in colours of their own: the system's quiet styles are drawn vibrant on the sheet's glass and plain
    // once it is opaque.
    .foregroundStyle(Colors.label, Colors.secondaryLabel, Colors.resting)
    .animation(reduceMotion ? Motion.reduced : Motion.slide, value: state.wait)
    .animation(reduceMotion ? Motion.reduced : Motion.tickIn, value: state.wait?.scanned)
    .presentationDetents(left.union([height]), selection: $height)
    .presentationDragIndicator(.hidden)
    .presentationSizing(.form.fitted(horizontal: false, vertical: !state.showsOtherWays))
  }

  // Its bar, with its ✕ until a read.
  private var sheetBar: some View {
    SheetBar(title: state.title, leave: state.wait == nil ? state.close : nil) {
      send(.scan(.cancel))
    }
  }

  // The camera and what stands with it, or the field for a Mac's name, as tall as they are: the sheet fits them and its
  // bar. Where the window is too short for them, as a phone turned sideways, they scroll. Under the other ways it has
  // neither.
  private var fitted: some View {
    ScrollView(.vertical) {
      ZStack(alignment: .top) {
        if state.showsName {
          AddMacPage(page: state.page, inSheet: true, nameAsks: nameAsked, nameOnly: true, send: send)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { proxy in
              proxy.size.height
            } action: { measured in
              name = measured
              fit()
            }
            .transition(arriving)
        } else if !state.showsOtherWays {
          scannerPart
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { proxy in
              proxy.size.height
            } action: { measured in
              scanner = measured
              fit()
            }
            .transition(leaving)
        }
      }
      .padding(.horizontal, SettingsLayout.columnInset)
      .frame(maxWidth: .infinity)
    }
    .scrollBounceBehavior(.basedOnSize)
    .ignoresSafeArea(.container, edges: isWide ? .horizontal : [])
  }

  // Whether the camera, how to scan and Type Its Name Instead take the sheet's whole width. What a read or the field
  // for a name brings keeps clear of the clock, as the card and the other ways do.
  private var isWide: Bool {
    !state.showsName && !state.showsOtherWays && state.wait == nil
      && ScanLayout.takesWholeWidth(text: textSize, isLow: isLow)
  }

  // Every other way to add a Mac, at the whole height.
  private var otherWays: some View {
    ScrollView {
      AddMacPage(page: state.page, inSheet: true, send: send)
        .padding(.horizontal, SettingsLayout.columnInset)
        .frame(maxWidth: .infinity)
    }
  }

  // The height follows what the sheet shows, on the spring of its change: the whole height for the other ways, else as
  // measured; a measure from before it is laid out changes nothing.
  private func fit() {
    let fitted = ScanLayout.fittedHeight(
      bar: bar,
      content: state.showsName ? name : scanner,
      least: state.showsName ? .zero : cameraHeight,
      foot: foot
    )
    guard let next = state.showsOtherWays ? .large : fitted.map(PresentationDetent.height), next != height else {
      return
    }
    // A form with two heights leaves the window's middle for its foot until it has one again.
    if rises {
      left.insert(height)
    }
    withAnimation(reduceMotion ? Motion.reduced : Motion.slide) {
      height = next
    }
  }

  // The camera going as the field for a Mac's name comes: it shrinks as it fades, or with Reduce Motion only fades. It
  // comes whole, under the other ways that give way to it.
  private var leaving: AnyTransition {
    let shrinks = ScaleTransition(ScanLayout.cameraLeaves)
    let goes = reduceMotion ? AnyTransition(.opacity) : AnyTransition(shrinks.combined(with: .opacity))
    return .asymmetric(insertion: .identity, removal: goes)
  }

  // The field for a Mac's name coming in the camera's place: it fades in.
  private var arriving: AnyTransition {
    AnyTransition(.opacity)
  }

  // The other ways coming over the camera, or lifting off it: a fade so quick that the two are hardly seen at once.
  private var covering: AnyTransition {
    AnyTransition(.opacity)
      .animation(Motion.strong(Motion.crossFade))
  }

  // How to scan or what was wrong with the last read, the camera, and Type Its Name Instead; or after a read the tick
  // over where they were, high enough to stand clear of the card at the foot.
  private var scannerPart: some View {
    ZStack(alignment: .top) {
      parts {
        step
          .frame(maxWidth: isLow ? .infinity : nil)
        camera
          .frame(maxWidth: .infinity)
          .frame(height: cameraHeight)
          .overlay {
            ScanFrame()
              .stroke(Colors.scanFrame, style: StrokeStyle(lineWidth: ScanLayout.frameLine, lineCap: .round))
              .frame(width: ScanLayout.frame, height: ScanLayout.frame)
              .allowsHitTesting(false)
              .accessibilityHidden(true)
          }
          .clipShape(RoundedRectangle(cornerRadius: Radius.group))
        if let typeName = state.typeName {
          Button {
            send(.scan(.typeName))
          } label: {
            Label(typeName, systemImage: "keyboard")
          }
          .buttonStyle(.capsule(.secondary, .page, fills: true))
        }
      }
      .opacity(state.wait == nil ? 1 : 0)
      .accessibilityHidden(while: state.wait != nil)
      if let wait = state.wait {
        read(wait.scanned)
          .transition(reduceMotion ? AnyTransition(.opacity) : AnyTransition(.scale.combined(with: .opacity)))
      }
    }
  }

  // How to scan over the camera over Type Its Name Instead; on a phone held sideways the camera at the leading side, as
  // tall as the room under the bar, and the two beside it, so nothing is under the sheet's edge.
  private var parts: AnyLayout {
    isLow ? AnyLayout(ScanBesideLayout(gap: Spacing.xl)) : AnyLayout(VStackLayout(spacing: Spacing.xl))
  }

  private var isLow: Bool {
    heightClass == .compact
  }

  private var cameraHeight: CGFloat {
    isLow ? ScanLayout.lowCamera : ScanLayout.camera
  }

  // The card coming up from the sheet's foot as it fades in; with Reduce Motion it only fades.
  private var rising: AnyTransition {
    let rise = MoveTransition(edge: .bottom)
    return reduceMotion ? AnyTransition(.opacity) : AnyTransition(rise.combined(with: .opacity))
  }

  // How to scan, or what was wrong with the last read, the one giving way to the other in the room how to scan takes,
  // so a sentence shorter than it leaves the camera where it is.
  private var step: some View {
    ZStack {
      Text(state.aim)
        .hidden()
      StateSlot(value: state.step) { step in
        Text(step)
      }
    }
    .font(Typography.body)
    .multilineTextAlignment(.center)
    .fixedSize(horizontal: false, vertical: true)
    .frame(maxWidth: stepWidth)
    // Past this the step takes a phone's whole screen and leaves the camera under it out of sight.
    .dynamicTypeSize(...ScanLayout.stepText)
  }

  // The tick in its green ring, over the chip that names the Mac scanned.
  private func read(_ scanned: String) -> some View {
    VStack(spacing: Spacing.m) {
      Image(systemName: "checkmark")
        .font(.system(size: ScanLayout.tickIcon, weight: .semibold))
        .foregroundStyle(Colors.live)
        .frame(width: ScanLayout.tick, height: ScanLayout.tick)
        .overlay {
          RoundedRectangle(cornerRadius: ScanLayout.tickCorner)
            .strokeBorder(Colors.live, lineWidth: ScanLayout.tickRing)
        }
        .accessibilityHidden(true)
      Text(scanned)
        .font(Typography.calloutTitle)
        .padding(.horizontal, Spacing.l)
        .frame(minHeight: ScanLayout.chip)
        .background(Colors.fill, in: Capsule())
    }
  }
}

#if DEBUG
  #Preview("How to scan, what was wrong with a read, the other ways and the field for a name alone") {
    HStack(spacing: Spacing.l) {
      ForEach(PreviewStates.scanSheets, id: \.name) { sample in
        ScanSheet(state: sample.state, rises: true) { _ in
        } camera: {
          ScanStandIn()
        }
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
      }
    }
  }

  #Preview("After a read, dark") {
    HStack(spacing: Spacing.l) {
      ForEach(PreviewStates.scanWaits, id: \.name) { sample in
        ScanSheet(state: sample.state, rises: true) { _ in
        } camera: {
          ScanStandIn()
        }
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
      }
    }
    .preferredColorScheme(.dark)
  }
#endif
