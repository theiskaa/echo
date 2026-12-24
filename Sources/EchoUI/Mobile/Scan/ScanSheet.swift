import SwiftUI

/// The sheet for adding a Mac on iOS. Where the device can scan it shows a bar with its title and the round ✕ that
/// closes it, how to scan, or for a moment what was wrong with the last read, the camera, with corners that say where
/// the code goes, and Type Its Name Instead, and it stands exactly as tall as those
/// (``ScanLayout/fittedHeight(bar:content:least:foot:)``). Type Its Name Instead puts the camera away and shows the
/// field for a Mac's name in its place, ready to type in, the sheet's height following on the same spring. Where the
/// camera can't scan, or where the person asked for the other ways, it shows every way to add a Mac at the whole
/// height, as the page for adding a Mac has them: the Macs found nearby, a Mac by its name, with why the camera can't
/// scan where it can't, or the row that opens it where the person was never asked about it, and where to get Echo for
/// the Mac. In a compact width, as on a phone, it is a sheet from the foot; in a regular width, as on an iPad or an
/// unfolded iPhone Duo, the system makes it a form in the middle, as tall as what it shows. A swipe down puts it away
/// as the ✕ does, and the camera stops. After a read that opens a visit the sheet stays, so the person keeps looking
/// where they scanned: the camera gives way to a tick in a green ring at the sheet's top, over the Mac's name, and a
/// card rises from the foot that says where the visit stands, with Cancel, the sheet's one way out then. It is generic
/// over the camera's view, as ``MobileMainView`` is over the picture: the camera is the front end's. Its bar is the one
/// Help › Gestures' sheet has. Its words keep one colour in either appearance.
struct ScanSheet<Camera: View>: View {
  let state: ScanSheetState
  let send: (MobileEvent) -> Void
  let camera: Camera
  // When the height it left goes, and when the field for a Mac's name takes the keyboard.
  private let timing = ScanSheetTiming()
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The height it stands at where it fits what it shows, as last measured, and the one it is leaving: the sheet
  // moves between two heights it has, where a height it no longer has would leave it at once.
  @State private var height = PresentationDetent.height(ScanLayout.firstHeight)
  @State private var left: PresentationDetent?
  // The heights of its bar, of the camera and what stands with it, of the field for a Mac's name, and of the room the
  // system keeps at its foot, as last measured.
  @State private var bar: CGFloat = .zero
  @State private var scanner: CGFloat = .zero
  @State private var name: CGFloat = .zero
  @State private var foot: CGFloat = .zero
  @ScaledMetric private var stepWidth = ScanLayout.stepWidth
  // How many times the person chose to type a Mac's name, as the field for it has been told: it takes the keyboard
  // once the sheet has gone to its height, since a sheet's height changes at once while the keyboard is up.
  @State private var nameAsked = 0

  init(
    state: ScanSheetState,
    send: @escaping (MobileEvent) -> Void,
    @ViewBuilder camera: () -> Camera
  ) {
    self.state = state
    self.send = send
    self.camera = camera()
  }

  var body: some View {
    Group {
      if showsPage {
        page
      } else {
        fitted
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
    .presentationDetents(showsPage ? [.large] : Set([height] + (left.map { [$0] } ?? [])), selection: detent)
    .presentationDragIndicator(.hidden)
    .presentationSizing(.form.fitted(horizontal: false, vertical: !showsPage))
  }

  // The height it stands at: the whole height where that is its only one.
  private var detent: Binding<PresentationDetent> {
    showsPage ? .constant(.large) : $height
  }

  // Whether it shows every way to add a Mac, at the whole height: where the camera can't scan, or where the person
  // asked for the other ways, until a read.
  private var showsPage: Bool {
    state.wait == nil && (!state.camera || state.opensLarge)
  }

  // Whether the field for a Mac's name stands in the camera's place.
  private var typesName: Bool {
    state.wait == nil && state.nameAsks > 0
  }

  // Its bar, with its ✕ until a read.
  private var sheetBar: some View {
    SheetBar(title: state.title, leave: state.wait == nil ? state.close : nil) {
      send(.scan(.cancel))
    }
  }

  // The bar and the camera and what stands with it, or the field for a Mac's name, as tall as they are: the sheet fits
  // them. Where the window is too short for them, as a phone turned sideways, what stands under the bar scrolls.
  private var fitted: some View {
    VStack(spacing: .zero) {
      sheetBar
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { measured in
          bar = measured
          fit()
        }
      ScrollView(.vertical) {
        ZStack(alignment: .top) {
          if typesName {
            AddMacPage(page: state.page, inSheet: true, nameAsks: nameAsked, nameOnly: true, send: send)
              .fixedSize(horizontal: false, vertical: true)
              .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
              } action: { measured in
                name = measured
                fit()
              }
              .transition(arriving)
          } else {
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
    }
    .frame(maxHeight: .infinity, alignment: .top)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.safeAreaInsets.bottom
    } action: { measured in
      foot = measured
      fit()
    }
    .animation(reduceMotion ? Motion.reduced : Motion.slide, value: typesName)
    .onChange(of: typesName) {
      fit()
    }
    // Once the move is over the height it left goes, so there is one height to stand at.
    .task(id: height) {
      if await timing.letsGoOfLeftHeight() {
        left = nil
      }
    }
    // The field for a Mac's name takes the keyboard once the sheet has moved to fit it.
    .task(id: state.nameAsks) {
      if let asks = await timing.nameAsks(state.nameAsks, typesName: typesName) {
        nameAsked = asks
      }
    }
  }

  // Every way to add a Mac, at the whole height, under the camera where it shows.
  private var page: some View {
    VStack(spacing: .zero) {
      sheetBar
      ScrollView {
        VStack(spacing: Spacing.xl) {
          if state.camera {
            scannerPart
          }
          AddMacPage(
            page: state.page,
            inSheet: true,
            underCamera: state.camera,
            nameAsks: state.nameAsks,
            send: send
          )
        }
        .padding(.horizontal, SettingsLayout.columnInset)
        .frame(maxWidth: .infinity)
      }
    }
  }

  // The height follows what the sheet shows as measured, on the spring of its change; a measure from before it is
  // laid out changes nothing.
  private func fit() {
    let fitted = ScanLayout.fittedHeight(
      bar: bar,
      content: typesName ? name : scanner,
      least: typesName ? .zero : ScanLayout.camera,
      foot: foot
    )
    guard let fitted, .height(fitted) != height else {
      return
    }
    left = height
    withAnimation(reduceMotion ? Motion.reduced : Motion.slide) {
      height = .height(fitted)
    }
  }

  // The camera going as the field for a Mac's name comes: it shrinks as it fades, or with Reduce Motion only fades.
  private var leaving: AnyTransition {
    let shrinks = ScaleTransition(ScanLayout.cameraLeaves)
    return reduceMotion ? AnyTransition(.opacity) : AnyTransition(shrinks.combined(with: .opacity))
  }

  // The field for a Mac's name coming in the camera's place: it fades in.
  private var arriving: AnyTransition {
    AnyTransition(.opacity)
  }

  // How to scan or what was wrong with the last read, the camera, and Type Its Name Instead; or after a read the tick
  // over where they were, high enough to stand clear of the card at the foot.
  private var scannerPart: some View {
    ZStack(alignment: .top) {
      VStack(spacing: Spacing.xl) {
        step
        camera
          .frame(maxWidth: .infinity)
          .frame(height: ScanLayout.camera)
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
      .accessibilityHidden(state.wait != nil)
      if let wait = state.wait {
        read(wait.scanned)
          .transition(reduceMotion ? AnyTransition(.opacity) : AnyTransition(.scale.combined(with: .opacity)))
      }
    }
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
  #Preview("How to scan, and what was wrong with a read") {
    HStack(spacing: Spacing.l) {
      ForEach(PreviewStates.scanSheets, id: \.name) { sample in
        ScanSheet(state: sample.state) { _ in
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
        ScanSheet(state: sample.state) { _ in
        } camera: {
          ScanStandIn()
        }
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
      }
    }
    .preferredColorScheme(.dark)
  }
#endif
