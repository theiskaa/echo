import SwiftUI

/// The card's header, in the title band over it: the Mac's name and where it stands with its dot, and while a visit
/// goes on, its controls and Disconnect, or Cancel while a code is checked, on a glass capsule of its own, all on the
/// window buttons' line with as much room above them as below. On full screen's dark bar its words turn pale and its
/// glass dark. The window can be dragged by it.
struct CardHeader: View {
  let header: HeaderState
  /// The inset before its words: its own beside the sidebar, clear of the window buttons and the toggle without it.
  let leading: CGFloat
  /// How much of its room its words hold back while the sidebar moves (``SidebarSlide``).
  let hold: CGFloat
  /// Whether it stands on the dark ground, as on full screen's bar.
  let onStage: Bool
  /// The window's own, handed on from it as it is: SwiftUI takes one wrapped in a closure on the way for a new one at
  /// every draw, and lays the header and its three bars of controls out again at each step of a resize. Over a picture
  /// a step then takes 4.8 ms (median; p95 6.5) and not 0.9 (p95 1.0), off screen on issBook (M5 Pro, macOS 27.0.1).
  let send: (MainWindowEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    HStack(spacing: MainLayout.headerGap) {
      HeaderTitle(header: header, onStage: onStage)
        .padding(.trailing, hold)
      Spacer(minLength: 0)
      HStack(spacing: MainLayout.controlGap) {
        if let controls = header.controls {
          HeaderControls(state: controls, pulse: header.pulse) { send(.main($0)) }
            .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
        }
        if let leave = header.leave {
          Button(leave) { send(.main(.viewer(.leave))) }
            .buttonStyle(.headerCapsule)
            .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
        }
      }
      .darkOnStage(onStage)
    }
    .padding(.leading, leading)
    .padding(.trailing, MainLayout.headerTrailing)
    .frame(height: WindowChrome.titleBand)
    .background {
      Color.clear
        .contentShape(Rectangle())
        #if os(macOS)
          .gesture(WindowDragGesture())
        #endif
    }
    .animation(reduceMotion ? Motion.reduced : Motion.headerInk, value: onStage)
  }
}

#if DEBUG
  #Preview("A Mac's page, connecting and on the stage") {
    VStack(spacing: 0) {
      CardHeader(header: PreviewStates.headerHome, leading: MainLayout.headerInset, hold: 0, onStage: false) { _ in }
        .background(Colors.card)
      CardHeader(header: PreviewStates.headerConnecting, leading: MainLayout.headerInset, hold: 0, onStage: false) {
        _ in
      }
      .background(Colors.card)
      CardHeader(header: PreviewStates.headerOnStage, leading: PreviewStates.headerBesideToggle, hold: 0, onStage: true)
      { _ in }
      .background(Colors.cardOnStage)
    }
    .frame(width: PreviewStates.cardWidth)
  }

  #Preview("A Mac's page and Cancel, dark") {
    VStack(spacing: 0) {
      CardHeader(header: PreviewStates.headerHome, leading: MainLayout.headerInset, hold: 0, onStage: false) { _ in }
      CardHeader(header: PreviewStates.headerChecking, leading: MainLayout.headerInset, hold: 0, onStage: false) {
        _ in
      }
    }
    .frame(width: PreviewStates.cardWidth)
    .background(Colors.card)
    .preferredColorScheme(.dark)
  }
#endif
