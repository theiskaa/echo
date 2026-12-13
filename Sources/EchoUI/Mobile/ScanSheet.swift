import SwiftUI

/// The sheet for adding a Mac on iOS. Where the device can scan it shows a bar with its title and Cancel, the camera,
/// under it how to scan, or for a moment what was wrong with the last read, and Type Your Mac's Name, and it stands
/// exactly as tall as those (``ScanLayout/fittedHeight(bar:content:least:foot:)``). Type Your Mac's Name puts the
/// camera away and shows the field for a Mac's name in its place, ready to type in, the sheet's height following on the
/// same spring. Where the camera can't scan, or where the person asked for the other ways, it shows every way to add a
/// Mac at the whole height, as the page for adding a Mac has them: why the camera can't scan where it can't, the Macs
/// found nearby, a Mac by its name, and where to get Echo for the Mac. In a compact width, as on a phone, it is a sheet
/// from the foot; in a regular width, as on an iPad or an unfolded iPhone Duo, the system makes it a form in the
/// middle, as tall as what it shows. A swipe down puts it away as Cancel does, and the camera stops. After a read that
/// opens a visit the sheet stays, so the person keeps looking where they scanned: the camera gives way to a tick in a
/// green ring where the code was, over the Mac's name, and a card rises from the foot that says where the visit stands,
/// with the sheet's one Cancel, which leaves the bar for it. It is generic over the camera's view, as
/// ``MobileMainView`` is over the picture: the camera is the front end's. Its bar is the one Help › Gestures' sheet
/// has. Its words keep one colour in either appearance.
struct ScanSheet<Camera: View>: View {
  let state: ScanSheetState
  /// Whether it rises from the foot, as in a window of a compact width; in a regular width the system makes it a form
  /// in the middle.
  let rises: Bool
  let send: (MobileEvent) -> Void
  let camera: Camera
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The height it stands at where it fits what it shows, as last measured, and the one it is leaving: the sheet
  // moves between two heights it has, where a height it no longer has would leave it at once.
  @State private var height = PresentationDetent.height(ScanLayout.firstHeight)
  @State private var left: PresentationDetent?
  // The heights of its bar, of the camera and its words, of the field for a Mac's name, and of the room the system
  // keeps at its foot, as last measured.
  @State private var bar: CGFloat = .zero
  @State private var scanner: CGFloat = .zero
  @State private var name: CGFloat = .zero
  @State private var foot: CGFloat = .zero
  // How many times the person chose to type a Mac's name, as the field for it has been told: it takes the keyboard
  // once the sheet has gone to its height, since a sheet's height changes at once while the keyboard is up.
  @State private var nameAsked = 0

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
    .background(Palette.page)
    // Its words in colours of their own: the system's quiet styles are drawn vibrant on the sheet's glass and plain
    // once it is opaque.
    .foregroundStyle(Palette.label, Palette.secondaryLabel, Palette.resting)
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

  // Its bar, with Cancel until a read.
  private var sheetBar: some View {
    SheetBar(title: state.title, done: state.wait == nil ? state.cancel : nil) {
      send(.scan(.cancel))
    }
  }

  // The bar and the camera and its words, or the field for a Mac's name, as tall as they are: the sheet fits them.
  // Where the window is too short for them, as a phone turned sideways, what stands under the bar scrolls.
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
        .padding(.horizontal, SettingsLayout.columnInset.leading)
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
      guard (try? await Task.sleep(for: .seconds(Motion.slideDuration))) != nil else {
        return
      }
      left = nil
    }
    // The field for a Mac's name takes the keyboard once the sheet has moved to fit it.
    .task(id: state.nameAsks) {
      guard typesName, (try? await Task.sleep(for: .seconds(Motion.slideDuration))) != nil else {
        return
      }
      nameAsked = state.nameAsks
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
          AddMacPage(page: state.page, inSheet: true, nameAsks: state.nameAsks, send: send)
        }
        .padding(.horizontal, SettingsLayout.columnInset.leading)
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

  // The camera, or after a read the tick where the code was, and under it how to scan or what was wrong with the
  // last read, with Type Your Mac's Name.
  private var scannerPart: some View {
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
