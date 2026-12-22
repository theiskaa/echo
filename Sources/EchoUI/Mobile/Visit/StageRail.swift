import SwiftUI

/// The rail beside a sideways picture (``StageStand``), in place of the system's bar and the keys row, top to bottom:
/// the two ways out, back to the list and Disconnect, round on glass a gap apart; the Mac's name and where it stands as
/// a menu of the bar's controls and the window's items; Watch · Control and the way to point side by side in one
/// capsule; and the keys (``KeyRail``), the joystick and the keyboard's key at the foot under the thumb. While the
/// person watches a Mac they may control it goes quiet: the ways out, the name, and at the thumb, where the keys will
/// stand, Take Control, round, with its words under it, and Actions above it where the row holds it, as the watching
/// bar is in the keys row's place under a picture held upright (``WatchingBar``), so nothing stands over the Mac's
/// picture; while the link is tried again Take Control fades out in place and Actions stays. While Echo's keyboard is
/// up, the keys leave it for the row on the keyboard, and it keeps its top.
struct StageRail: View {
  let bar: HeaderState
  /// The window's own items, for the name's menu and the way to point.
  let items: WindowItemsState?
  /// The keys on the rail; nil while they don't show there, as while Echo's keyboard brings them to the picture's foot.
  let keys: KeyRowState?
  /// What stands at the thumb while the person watches a Mac they may control; nil otherwise.
  let watching: WatchingBarState?
  /// Which side of the page it stands on.
  let side: StageStand.Side
  /// How wide the panel of the Mac's commands is, over the picture's room.
  let panelWidth: CGFloat
  let send: (MobileEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(alignment: .leading, spacing: RailLayout.spacing) {
      waysOut
      name
      if let watching {
        Spacer(minLength: .zero)
        watchingFoot(watching)
      } else {
        if let controls = bar.controls {
          modes(controls)
        }
        if let keys {
          // On the curve Echo's keyboard comes and goes on, as the row the keys go to on it.
          KeyRail(state: keys, side: side, panelWidth: panelWidth) { send(.keys($0)) }
            .transition(KeyRowEntrance(travels: !reduceMotion))
        }
      }
    }
    .padding(.horizontal, RailLayout.side)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  // Back to the list and Disconnect, or Cancel before the Mac let this device in.
  private var waysOut: some View {
    HStack(spacing: RailLayout.waysOutGap) {
      if let back = items?.back {
        round(back, symbol: Self.backSymbol) { send(.goBack) }
      }
      if let leave = bar.leave {
        round(leave, symbol: MobileBarLayout.leaveSymbol) { send(.main(.viewer(.leave))) }
      }
    }
    .dynamicTypeSize(...RailLayout.largestText)
  }

  private func round(_ name: String, symbol: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
        .barGlyph()
    }
    .buttonStyle(.plain)
    .glassEffect(.regular.interactive(), in: .circle)
    .help(name)
    .accessibilityLabel(name)
    .accessibilityShowsLargeContentViewer()
  }

  // The Mac's name, its sound marked after it, over where the Mac stands, as a menu of the bar's controls and the
  // window's items, the sound among them.
  private var name: some View {
    Menu {
      PaletteMenuItem(title: items?.menuPalette) { send(.openPalette) }
      if let controls = bar.controls {
        ControlsMenuItems(state: controls, modes: false) { send(.main($0)) }
      }
      if let items {
        ViewMenuItems(state: items, pointing: false, sound: bar.controls?.sound, send: send)
      }
    } label: {
      VStack(alignment: .leading, spacing: .zero) {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
          Text(bar.name)
            .font(Typography.headline)
          if let sound = bar.controls?.sound {
            Image(systemName: sound.symbol)
              .font(Typography.soundMark)
              .foregroundStyle(.secondary)
              .accessibilityLabel(sound.value)
          }
          Image(systemName: Self.menuSymbol)
            .font(Typography.small)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
        }
        StateLine(detail: bar.status, dot: bar.dot?.color)
          .font(Typography.small)
          .foregroundStyle(.secondary)
      }
      .lineLimit(1)
      .foregroundStyle(Color.primary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .contentShape(Rectangle())
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.isHeader)
    }
    .buttonStyle(.plain)
    .modifier(ModeSwitchMotion(value: bar.status))
    .accessibilityShowsLargeContentViewer()
    .dynamicTypeSize(...RailLayout.largestText)
  }

  // Watch · Control and the way to point, side by side in one capsule.
  private func modes(_ controls: ViewerChromeState) -> some View {
    HStack(spacing: .zero) {
      ModeButton(state: controls, pulse: bar.pulse) { send(.main($0)) }
        .frame(maxWidth: .infinity)
      if let pointing = items?.pointing {
        Button {
          send(.switchPointing)
        } label: {
          Image(systemName: pointing.symbol)
            .barGlyph()
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .help(pointing.title)
        .accessibilityLabel(pointing.title)
        .accessibilityShowsLargeContentViewer()
      }
    }
    .glassEffect(.regular, in: .capsule)
    .dynamicTypeSize(...RailLayout.largestText)
  }

  // Actions where the row holds it, and Take Control under the thumb, round, with its words under it.
  private func watchingFoot(_ watching: WatchingBarState) -> some View {
    VStack(spacing: WatchingBarLayout.railGap) {
      if let actions = watching.actions {
        Button {
          send(.openPalette)
        } label: {
          Image(systemName: KeyRowSymbols.palette)
            .font(Typography.pageButton)
        }
        .buttonStyle(.circle(.secondary, WatchingBarLayout.railButton))
        .help(actions)
        .accessibilityLabel(actions)
        .accessibilityShowsLargeContentViewer {
          Label(actions, systemImage: KeyRowSymbols.palette)
        }
      }
      take(watching)
    }
    .frame(maxWidth: .infinity)
    .padding(.bottom, RailLayout.inset)
    .dynamicTypeSize(...RailLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: watching.reconnecting)
  }

  // Take Control, round, with its words under it, faded out in place while the link is tried again.
  private func take(_ watching: WatchingBarState) -> some View {
    VStack(spacing: WatchingBarLayout.railGap) {
      Button {
        send(.main(.viewer(.control)))
      } label: {
        Image(systemName: Self.takeSymbol)
          .font(Typography.pageButton)
      }
      .buttonStyle(.circle(.primary, WatchingBarLayout.railButton))
      .accessibilityLabel(watching.take)
      Text(watching.take)
        .font(Typography.headline)
        .lineLimit(1)
        .minimumScaleFactor(WatchingBarLayout.leastScale)
        .accessibilityHidden(true)
    }
    .opacity(watching.reconnecting ? 0 : 1)
    .disabled(watching.reconnecting)
    .accessibilityHidden(watching.reconnecting)
  }

  private static let backSymbol = "chevron.backward"
  private static let menuSymbol = "chevron.down"
  private static let takeSymbol = "cursorarrow"
}

#if DEBUG
  #Preview("Beside a sideways phone's picture, on either side: controlling, then watching; light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.l) {
        ForEach([StageStand.Side.leading, .trailing], id: \.self) { side in
          ForEach([false, true], id: \.self) { watches in
            StageRail(
              bar: PreviewStates.headerOnStage,
              items: PreviewStates.windowItems(keys: "Hide Keys", sends: !watches),
              keys: PreviewStates.keyRow,
              watching: watches ? PreviewStates.watchingBar : nil,
              side: side,
              panelWidth: 600
            ) { _ in }
            .coordinateSpace(KeyRowLayout.room)
            .frame(width: RailLayout.width(key: KeyRowLayout.key) + RailLayout.side * 2, height: 390)
          }
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
