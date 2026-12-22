import SwiftUI

/// The picture's controls on the Mac's card: the display, Watch · Control, Fit · 100%, the stats and full screen,
/// glass capsules in one glass container so they are drawn in one pass and never sample
/// each other. Narrow, the segments show their icons only, then Fit · 100% and the display give way. iOS's bar holds
/// Watch · Control alone (``ModeSegments``) and folds the rest into a menu (``FoldedControls``).
struct HeaderControls: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  let pulse: Int
  let send: (MainEvent) -> Void

  var body: some View {
    ViewThatFits(in: .horizontal) {
      controls(iconsOnly: false, full: true)
      controls(iconsOnly: true, full: true)
      controls(iconsOnly: true, full: false)
    }
  }

  // Fit and 100%, as the capsule shows them.
  private var scales: [SegmentedCapsule<ViewerScale>.Item] {
    ControlsMenuItems.scales(state)
  }

  private func controls(iconsOnly: Bool, full: Bool) -> some View {
    GlassEffectContainer(spacing: MainLayout.controlGap) {
      HStack(spacing: MainLayout.controlGap) {
        if full, let shown = state.shownDisplayName {
          displayMenu(shown)
        }
        ModeSegments(state: state, pulse: pulse, iconsOnly: iconsOnly, send: send)
        if full {
          SegmentedCapsule(label: state.scaleLabel, items: scales, selected: state.shownScale) {
            send(.viewer(.scale($0)))
          }
        }
        HStack(spacing: 0) {
          iconButton(Self.statsSymbol, state.stats, selected: state.showsStats) { send(.viewer(.toggleStats)) }
          iconButton(state.fullScreenSymbol, state.fullScreen, selected: false) {
            send(.toggleFullScreen)
          }
        }
        .padding(Spacing.xxs)
        .controlFace(in: .capsule)
      }
    }
  }

  // The display's menu: its name beside its symbol.
  private func displayMenu(_ shown: String) -> some View {
    Menu {
      DisplayPicker(state: state, shown: shown, send: send)
    } label: {
      Label(shown, systemImage: Self.displaySymbol)
        .labelStyle(.titleAndIcon)
        .font(Typography.callout)
        .padding(.horizontal, Spacing.m)
        .controlHeight(ViewerLayout.control)
        .contentShape(ControlTouch.capsule)
    }
    .menuStyle(.button)
    .buttonStyle(.plain)
    .controlFace(in: .capsule)
    .fixedSize()
  }

  private static var displaySymbol: String {
    ControlsMenuItems.displaySymbol
  }

  private static var statsSymbol: String {
    ControlsMenuItems.statsSymbol
  }

  private func iconButton(
    _ symbol: String,
    _ name: String,
    selected: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
        .font(.system(size: ViewerLayout.icon))
        .frame(width: ControlLayout.segment, height: ControlLayout.segment)
        .background(selected ? Colors.segment : .clear, in: Circle())
        .contentShape(ControlTouch.circle)
        // Lit as the stats card fades in, and let go as it fades out.
        .animation(Motion.strong(Motion.crossFade), value: selected)
    }
    .buttonStyle(.plain)
    .help(name)
    .accessibilityLabel(name)
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

#if DEBUG
  #Preview("Controlling, on the dark card") {
    HeaderControls(state: PreviewStates.controlling, pulse: 0) { _ in }
      .padding()
      .background(Colors.cardOnStage)
      .environment(\.colorScheme, .dark)
  }

  #Preview("Narrow") {
    HeaderControls(state: PreviewStates.controlling, pulse: 0) { _ in }
      .frame(width: 300)
      .padding()
  }
#endif
