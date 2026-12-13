import SwiftUI

/// The sheet that scans a Mac's code on iOS: a bar with its title and Cancel, the camera, and under it how to scan, or
/// for a moment what was wrong with the last read, over the way to the page for adding a Mac by the other ways. After a
/// read that opens a visit the sheet stays, so the person keeps looking where they scanned: the camera gives way to a
/// tick in a green ring where the code was, over the Mac's name, and a card rises from the foot that says where the
/// visit stands, with the sheet's one Cancel, which leaves the bar for it. It is generic over the camera's view, as
/// ``MobileMainView`` is over the picture: the camera is the front end's. Its bar is the one Help › Gestures' sheet
/// has.
struct ScanSheet<Camera: View>: View {
  let state: ScanSheetState
  let cancel: () -> Void
  /// Other ways to add a Mac: puts the sheet away for the page for adding a Mac.
  let otherWays: () -> Void
  @ViewBuilder let camera: Camera
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: 0) {
      SheetBar(title: state.title, done: state.wait == nil ? state.cancel : nil, close: cancel)
      ZStack(alignment: .top) {
        camera
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .clipShape(RoundedRectangle(cornerRadius: Radius.group))
          .opacity(state.wait == nil ? 1 : 0)
          .accessibilityHidden(state.wait != nil)
        if let wait = state.wait {
          read(wait.scanned)
            .padding(.top, Spacing.xxxl)
            .transition(reduceMotion ? AnyTransition(.opacity) : AnyTransition(.scale.combined(with: .opacity)))
        }
      }
      .padding(.horizontal, SettingsLayout.columnInset.leading)
      VStack(spacing: Spacing.xs) {
        under
          .font(Typography.small)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
        Button(state.otherWays, action: otherWays)
          .font(Typography.body)
          .buttonStyle(.borderless)
          .frame(minHeight: ControlLayout.pageButton)
      }
      .frame(maxWidth: .infinity)
      .padding(SettingsLayout.columnInset)
      .opacity(state.wait == nil ? 1 : 0)
      .accessibilityHidden(state.wait != nil)
    }
    .overlay(alignment: .bottom) {
      if let wait = state.wait {
        ScanWaitCard(wait: wait, cancel: cancel)
          .transition(rising)
      }
    }
    .background(Palette.page)
    .animation(reduceMotion ? Motion.reduced : Motion.slide, value: state.wait)
    .animation(reduceMotion ? Motion.reduced : Motion.tickIn, value: state.wait?.scanned)
  }

  // The card coming up from the sheet's foot as it fades in; with Reduce Motion it only fades.
  private var rising: AnyTransition {
    let rise = MoveTransition(edge: .bottom)
    return reduceMotion ? AnyTransition(.opacity) : AnyTransition(rise.combined(with: .opacity))
  }

  @ViewBuilder private var under: some View {
    switch state.under {
    case .aim(let line):
      Text(line)
        .foregroundStyle(.secondary)
    case .note(let note):
      Text(note)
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
        ScanSheet(state: sample.state) {
        } otherWays: {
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
        ScanSheet(state: sample.state) {
        } otherWays: {
        } camera: {
          ScanStandIn()
        }
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
      }
    }
    .preferredColorScheme(.dark)
  }
#endif
