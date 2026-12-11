import SwiftUI

/// The picture's controls: the display, Watch · Control, Fit · 100%, the stats and, where the window has the button,
/// full screen. On the Mac's card they are glass capsules, in one glass container so they are drawn in one pass and
/// never sample each other; on iOS's bar they stand on the neutral fill. Narrow, the segments show their icons only,
/// then Fit · 100% and the display give way. Folded, for a bar with no room for them beside the Mac's name, they are
/// one menu of the same choices, with the same events, and whatever the window adds after them, as iOS's Show Keys;
/// where that bar has room for Watch and Control too, they stand before the menu as one round button
/// (``ModeButton``), and the menu leaves them out.
struct HeaderControls<More: View>: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  let pulse: Int
  /// How Watch and Control show: as two segments among the controls, or, folded into one menu, as one button beside it
  /// or in it.
  var modeSwitch = ModeSwitch.segments
  let send: (MainEvent) -> Void
  /// What the folded menu holds after the controls.
  @ViewBuilder let more: More

  var body: some View {
    if modeSwitch != .segments {
      if modeSwitch == .button {
        ModeButton(state: state, modes: modes, pulse: pulse, send: send)
      }
      menu
    } else {
      ViewThatFits(in: .horizontal) {
        controls(iconsOnly: false, full: true)
        controls(iconsOnly: true, full: true)
        controls(iconsOnly: true, full: false)
      }
    }
  }

  // Watch and Control, as the capsule and the folded menu show them.
  private var modes: [SegmentedCapsule<ViewerMode>.Item] {
    [
      .init(value: .watching, title: state.watch, symbol: "eye", help: state.watchHelp),
      .init(value: .controlling, title: state.control, symbol: "cursorarrow", accent: true, help: state.controlHelp),
    ]
  }

  // Fit and 100%, as the capsule and the folded menu show them.
  private var scales: [SegmentedCapsule<ViewerScale>.Item] {
    [.init(value: .fit, title: state.fit), .init(value: .actual, title: state.actual)]
  }

  private var shownDisplay: Binding<Int> {
    Binding(get: { state.shownDisplay }, set: { send(.viewer(.showDisplay($0))) })
  }

  private var showsStats: Binding<Bool> {
    Binding(get: { state.showsStats }, set: { _ in send(.viewer(.toggleStats)) })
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
      items: modes,
      selected: state.chosen,
      iconsOnly: iconsOnly,
      pulse: pulse
    ) { mode in
      send(.viewer(mode == .watching ? .watch : .control))
    }
    .disabled(!state.canControl)
  }

  private var menu: some View {
    ViewMenu(title: state.controlsMenu, grouped: modeSwitch == .button) {
      if let shown = state.shownDisplayName {
        displays(shown)
      }
      if modeSwitch == .menu {
        Picker(selection: Binding(get: { state.chosen }, set: { send(.viewer($0 == .watching ? .watch : .control)) })) {
          ForEach(modes, id: \.value) { item in
            Label(item.title, systemImage: item.symbol ?? "")
              .tag(item.value)
          }
        } label: {
          Text(state.modeLabel)
        }
        .pickerStyle(.inline)
        .disabled(!state.canControl)
      }
      Picker(selection: Binding(get: { state.shownScale }, set: { $0.map { send(.viewer(.scale($0))) } })) {
        ForEach(scales, id: \.value) { item in
          Text(item.title)
            .tag(Optional(item.value))
        }
      } label: {
        Text(state.scaleLabel)
      }
      .pickerStyle(.inline)
      Toggle(isOn: showsStats) {
        Label(state.stats, systemImage: Self.statsSymbol)
      }
      more
    }
  }

  // The displays to choose from, a checkmark on the one shown, as in any menu of choices.
  private func displays(_ shown: String) -> some View {
    Picker(shown, selection: shownDisplay) {
      ForEach(Array(state.displays.enumerated()), id: \.offset) { index, name in
        Text(name)
          .tag(index)
      }
    }
    .pickerStyle(.inline)
    .labelsHidden()
  }

  private func displayMenu(_ shown: String) -> some View {
    Menu {
      displays(shown)
    } label: {
      // Its name always shows beside its symbol, also where a bar would show a label's symbol alone.
      Label(shown, systemImage: "display")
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

  private static var statsSymbol: String {
    "waveform.path.ecg"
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

extension HeaderControls where More == EmptyView {
  /// Creates the controls, the folded menu holding them alone.
  ///
  /// - Parameters:
  ///   - state: What they draw.
  ///   - pulse: Bumped when the person clicks the picture while watching.
  ///   - modeSwitch: How Watch and Control show.
  ///   - send: Receives what the person does.
  init(
    state: ViewerChromeState,
    pulse: Int,
    modeSwitch: ModeSwitch = .segments,
    send: @escaping (MainEvent) -> Void
  ) {
    self.init(state: state, pulse: pulse, modeSwitch: modeSwitch, send: send) {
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
