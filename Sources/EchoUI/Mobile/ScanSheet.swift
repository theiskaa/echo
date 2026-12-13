import SwiftUI

/// The sheet for adding a Mac on iOS: a bar with its title and Cancel, then, where the device can scan, the camera and
/// under it how to scan, or for a moment what was wrong with the last read, with Type Your Mac's Name, which takes the
/// sheet to its whole height with the field for a Mac's name ready to type in; and under that every other way to add a
/// Mac, as the page for adding a Mac has them: why the camera can't scan where it can't, the Macs found nearby, a Mac
/// by its name, and where to get Echo for the Mac. In a compact width, as on a phone, it is a sheet from the foot that
/// opens at the height of the camera and its words, with the grabber, and drags up to the whole height; in a regular
/// width, as on an iPad or an unfolded iPhone Duo, the system makes it a form in the middle. A swipe down puts it away
/// as Cancel does, and the camera stops. After a read that opens a visit the sheet stays, so the person keeps looking
/// where they scanned: the camera gives way to a tick in a green ring where the code was, over the Mac's name, and a
/// card rises from the foot that says where the visit stands, with the sheet's one Cancel, which leaves the bar for it.
/// It is generic over the camera's view, as ``MobileMainView`` is over the picture: the camera is the front end's. Its
/// bar is the one Help › Gestures' sheet has. Its words keep one colour at every height and in either appearance.
struct ScanSheet<Camera: View>: View {
  let state: ScanSheetState
  /// Whether it rises from the foot at its heights, as in a window of a compact width; in a regular width the system
  /// makes it a form in the middle, at the one height it gives a form.
  let rises: Bool
  let send: (MobileEvent) -> Void
  let camera: Camera
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The height that shows the bar, the camera and its words whole: the sheet's first height.
  @State private var firstHeight = ScanLayout.firstHeight
  // The height it stands at: first the camera's, or the whole height where it shows no camera or opens there.
  @State private var detent: PresentationDetent

  init(
    state: ScanSheetState,
    rises: Bool = true,
    send: @escaping (MobileEvent) -> Void,
    @ViewBuilder camera: () -> Camera
  ) {
    self.state = state
    self.rises = rises
    self.send = send
    self.camera = camera()
    _detent = State(initialValue: state.camera && !state.opensLarge ? .height(ScanLayout.firstHeight) : .large)
  }

  var body: some View {
    VStack(spacing: 0) {
      SheetBar(title: state.title, done: state.wait == nil ? state.cancel : nil) {
        send(.scan(.cancel))
      }
      ScrollView {
        VStack(spacing: Spacing.xl) {
          if state.camera || state.wait != nil {
            scanner
          }
          AddMacPage(page: state.page, inSheet: true, typesName: state.typesName, send: send)
            .opacity(state.wait == nil ? 1 : 0)
            .accessibilityHidden(state.wait != nil)
        }
        .padding(.horizontal, SettingsLayout.columnInset.leading)
        .frame(maxWidth: .infinity)
      }
      .scrollDisabled(state.wait != nil)
    }
    .coordinateSpace(.named(ScanLayout.space))
    .overlay(alignment: .bottom) {
      if let wait = state.wait {
        ScanWaitCard(wait: wait) {
          send(.scan(.cancel))
        }
        .transition(rising)
      }
    }
    .background(Palette.page)
    // Its words in colours of their own: the system's quiet styles are drawn vibrant on the sheet's glass at its
    // first height and plain once it is opaque at its full height, so they changed colour as it was dragged up.
    .foregroundStyle(Palette.label, Palette.secondaryLabel, Palette.resting)
    .animation(reduceMotion ? Motion.reduced : Motion.slide, value: state.wait)
    .animation(reduceMotion ? Motion.reduced : Motion.tickIn, value: state.wait?.scanned)
    .presentationDetents(
      rises ? [.height(firstHeight), .large] : [.large],
      selection: rises ? $detent : .constant(.large)
    )
    .presentationDragIndicator(rises ? .visible : .hidden)
    .presentationSizing(.form)
    .onChange(of: state.typesName) { _, types in
      if types {
        detent = .large
      }
    }
  }

  // The camera, or after a read the tick where the code was, and under it how to scan or what was wrong with the
  // last read; its foot sets the sheet's first height.
  private var scanner: some View {
    VStack(spacing: Spacing.s) {
      ZStack(alignment: .top) {
        camera
          .frame(maxWidth: .infinity)
          .frame(height: ScanLayout.camera)
          .clipShape(RoundedRectangle(cornerRadius: Radius.group))
          .opacity(state.wait == nil ? 1 : 0)
          .accessibilityHidden(state.wait != nil)
        if let wait = state.wait {
          read(wait.scanned)
            .padding(.top, Spacing.xxxl)
            .transition(reduceMotion ? AnyTransition(.opacity) : AnyTransition(.scale.combined(with: .opacity)))
        }
      }
      VStack(spacing: Spacing.m) {
        under
          .font(Typography.small)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
        if let typeName = state.typeName {
          Button {
            send(.scan(.typeName))
          } label: {
            Label(typeName, systemImage: "keyboard")
          }
          .buttonStyle(.capsule(.secondary, .large))
        }
      }
      .padding(.bottom, Spacing.s)
      .opacity(state.wait == nil ? 1 : 0)
      .accessibilityHidden(state.wait != nil)
    }
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.frame(in: .named(ScanLayout.space))
        .maxY
    } action: { foot in
      settle(at: foot)
    }
  }

  // The first height follows the foot of the camera's words, the sheet staying at it where it stood there.
  private func settle(at foot: CGFloat) {
    let reach = foot + Spacing.l
    let height = reach.rounded()
    guard height != firstHeight else {
      return
    }
    let atFirst = detent == .height(firstHeight)
    firstHeight = height
    if atFirst {
      detent = .height(height)
    }
  }

  // The card coming up from the sheet's foot as it fades in; with Reduce Motion it only fades.
  private var rising: AnyTransition {
    let rise = MoveTransition(edge: .bottom)
    return reduceMotion ? AnyTransition(.opacity) : AnyTransition(rise.combined(with: .opacity))
  }

  // How to scan, or what was wrong with the last read, in one place, the one giving way to the other there.
  private var under: some View {
    StateSlot(value: state.under) { under in
      switch under {
      case .aim(let line):
        Text(line)
          .foregroundStyle(.secondary)
      case .note(let note):
        Text(note)
      }
    }
  }

  // The tick in its green ring where the code was read, over the chip that names the Mac scanned.
  private func read(_ scanned: String) -> some View {
    VStack(spacing: Spacing.l) {
      Image(systemName: "checkmark")
        .font(.system(size: ScanLayout.tickIcon, weight: .semibold))
        .foregroundStyle(Palette.live)
        .frame(width: ScanLayout.tick, height: ScanLayout.tick)
        .overlay {
          RoundedRectangle(cornerRadius: ScanLayout.tickCorner)
            .strokeBorder(Palette.live, lineWidth: ScanLayout.tickRing)
        }
        .accessibilityHidden(true)
      Text(scanned)
        .font(Typography.calloutTitle)
        .padding(.horizontal, Spacing.l)
        .frame(minHeight: ScanLayout.chip)
        .background(Palette.fill, in: Capsule())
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
