import SwiftUI

/// The picture's controls: the display, Watch · Control, Fit · 100%, the stats and, where the window has the button,
/// full screen. On the Mac's card they are glass capsules, in one glass container so they are drawn in one pass and
/// never sample each other; on iOS's bar they stand on the neutral fill. Narrow, the segments show their icons only,
/// then Fit · 100% and the display give way. Folded, for a bar with no room for them beside the Mac's name, they are
/// one menu of the same choices, with the same events, and whatever the window adds after them, as iOS's Show Keys;
/// where that bar has room for Watch and Control too, they stand before the menu as one round button
/// (``ModeButton``), and the menu leaves them out. What the window puts first in that menu stands before them.
struct HeaderControls<Lead: View, More: View>: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  let pulse: Int
  /// How Watch and Control show: as two segments among the controls, or, folded into one menu, as one button beside it
  /// or in it.
  var modeSwitch = ModeSwitch.segments
  /// Whether the segments stand on a bar of the middle width (``MobileBarLayout/middle``): the display as its symbol,
  /// Watch · Control as theirs.
  var middle = false
  let send: (MainEvent) -> Void
  /// What the folded menu holds before the controls.
  @ViewBuilder let lead: Lead
  /// What the folded menu holds after the controls.
  @ViewBuilder let more: More

  var body: some View {
    if modeSwitch != .segments {
      if modeSwitch == .button {
        ModeButton(state: state, pulse: pulse, send: send)
      }
      menu
    } else {
      ViewThatFits(in: .horizontal) {
        if !middle {
          controls(iconsOnly: false, full: true)
        }
        controls(iconsOnly: true, full: true)
        controls(iconsOnly: true, full: false)
      }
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
        modeSegments(iconsOnly: iconsOnly)
        if full {
          SegmentedCapsule(label: state.scaleLabel, items: scales, selected: state.shownScale) {
            send(.viewer(.scale($0)))
          }
        }
        HStack(spacing: 0) {
          iconButton(Self.statsSymbol, state.stats, selected: state.showsStats) { send(.viewer(.toggleStats)) }
          if ViewerLayout.windowHasFullScreen {
            iconButton(state.fullScreenSymbol, state.fullScreen, selected: false) {
              send(.toggleFullScreen)
            }
          }
        }
        .padding(Spacing.xxs)
        .controlFace(in: .capsule)
      }
    }
  }

  // Watch · Control as one capsule, the same on the card and on the bar.
  private func modeSegments(iconsOnly: Bool) -> some View {
    SegmentedCapsule(
      label: state.modeLabel,
      items: state.modes,
      selected: state.chosen,
      iconsOnly: iconsOnly,
      pulse: pulse,
      glide: Motion.modeSegment,
      fades: Motion.modeSegmentFades
    ) { mode in
      send(.viewer(mode.event))
    }
    .disabled(!state.canControl)
  }

  private var menu: some View {
    ViewMenu(title: state.controlsMenu, grouped: modeSwitch == .button) {
      lead
      ControlsMenuItems(state: state, modes: modeSwitch == .menu, send: send)
      more
    }
  }

  // The display's menu: its name beside its symbol, also where a bar would show a label's symbol alone; on a bar of the
  // middle width its symbol alone, in a round face, still named.
  private func displayMenu(_ shown: String) -> some View {
    Menu {
      DisplayPicker(state: state, shown: shown, send: send)
    } label: {
      if middle {
        Image(systemName: Self.displaySymbol)
          .font(.system(size: ViewerLayout.icon))
          .frame(width: ViewerLayout.control, height: ViewerLayout.control)
          .contentShape(ControlTouch.circle)
          .accessibilityLabel(shown)
      } else {
        Label(shown, systemImage: Self.displaySymbol)
          .labelStyle(.titleAndIcon)
          .font(Typography.callout)
          .padding(.horizontal, Spacing.m)
          .controlHeight(ViewerLayout.control)
          .contentShape(ControlTouch.capsule)
      }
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
        .background(selected ? Palette.segment : .clear, in: Circle())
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

extension HeaderControls where Lead == EmptyView, More == EmptyView {
  /// Creates the controls, the folded menu holding them alone.
  ///
  /// - Parameters:
  ///   - state: What they draw.
  ///   - pulse: Bumped when the person clicks the picture while watching.
  ///   - modeSwitch: How Watch and Control show.
  ///   - middle: Whether the segments stand on a bar of the middle width.
  ///   - send: Receives what the person does.
  init(
    state: ViewerChromeState,
    pulse: Int,
    modeSwitch: ModeSwitch = .segments,
    middle: Bool = false,
    send: @escaping (MainEvent) -> Void
  ) {
    self.init(state: state, pulse: pulse, modeSwitch: modeSwitch, middle: middle, send: send) {
      EmptyView()
    } more: {
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("Controlling, on the dark card") {
    HeaderControls(state: PreviewStates.controlling, pulse: 0) { _ in }
      .padding()
      .background(Palette.cardOnStage)
      .environment(\.colorScheme, .dark)
  }

  #Preview("Folded") {
    HeaderControls(state: PreviewStates.controlling, pulse: 0, modeSwitch: .menu) { _ in }
      .padding()
  }

  #Preview("Narrow") {
    HeaderControls(state: PreviewStates.controlling, pulse: 0) { _ in }
      .frame(width: 300)
      .padding()
  }
#endif
