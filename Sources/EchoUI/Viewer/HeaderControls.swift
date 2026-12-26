import SwiftUI

/// The picture's controls on the Mac's card: the display, Watch · Control, Fit · 100%, the stats and full screen,
/// glass capsules in one glass container so they are drawn in one pass and never sample each other. Where they don't
/// all fit, Watch · Control stays and the rest go together into one menu beside it (``HeaderMenu``), so none is lost;
/// narrower still, the two show their symbols alone. iOS's bar holds the display (``DisplayButton``) and
/// Watch · Control (``ModeSegments``) and folds the rest into a menu (``FoldedControls``).
struct HeaderControls: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  let pulse: Int
  let send: (MainEvent) -> Void

  var body: some View {
    ViewThatFits(in: .horizontal) {
      group {
        if let shown = state.shownDisplayName {
          displayMenu(shown)
        }
        modes(iconsOnly: false)
        SegmentedCapsule(label: state.scaleLabel, items: scales, selected: state.shownScale) {
          send(.viewer(.scale($0)))
        }
        statsAndFullScreen
      }
      folded(iconsOnly: false)
      folded(iconsOnly: true)
    }
  }

  // Fit and 100%, as the capsule shows them.
  private var scales: [SegmentedCapsule<ViewerScale>.Item] {
    ControlsMenuItems.scales(state)
  }

  private func folded(iconsOnly: Bool) -> some View {
    group {
      modes(iconsOnly: iconsOnly)
      HeaderMenu(state: state, send: send)
    }
  }

  private func group<Controls: View>(@ViewBuilder _ controls: () -> Controls) -> some View {
    GlassEffectContainer(spacing: MainLayout.controlGap) {
      HStack(spacing: MainLayout.controlGap, content: controls)
    }
  }

  private func modes(iconsOnly: Bool) -> some View {
    ModeSegments(state: state, pulse: pulse, iconsOnly: iconsOnly, send: send)
  }

  private var statsAndFullScreen: some View {
    HStack(spacing: 0) {
      iconButton(Self.statsSymbol, state.stats, selected: state.showsStats) { send(.viewer(.toggleStats)) }
      iconButton(state.fullScreenSymbol, state.fullScreen, selected: false) {
        send(.toggleFullScreen)
      }
    }
    .padding(Spacing.xxs)
    .controlFace(in: .capsule)
  }

  // The display's menu: its name beside its symbol.
  private func displayMenu(_ shown: String) -> some View {
    Menu {
      DisplayPicker(state: state, send: send)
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

  #Preview("Folded, by their words and by their symbols") {
    VStack(alignment: .trailing, spacing: Spacing.l) {
      ForEach([CGFloat(400), 200], id: \.self) { width in
        HeaderControls(state: PreviewStates.controlling, pulse: 0) { _ in }
          .frame(width: width)
      }
    }
    .padding()
  }
#endif
