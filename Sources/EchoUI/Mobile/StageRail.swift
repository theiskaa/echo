import SwiftUI

/// The rail beside a sideways picture (``StageStand``), in place of the system's bar and the keys row, top to bottom:
/// the two ways out, back to the list and Disconnect, round on glass a gap apart; the Mac's name and where it stands as
/// a menu of the bar's controls and the window's items; Watch · Control and the way to point side by side in one
/// capsule; and the keys (``KeyRail``), the joystick and the keyboard's key at the foot under the thumb. While the
/// person watches a Mac they may control it goes quiet: the ways out, the name, and at the thumb that touches stay
/// here and Take Control, so nothing stands over the Mac's picture. While Echo's keyboard is up, the keys leave it for
/// the row on the keyboard, and it keeps its top.
struct StageRail: View {
  let bar: HeaderState
  /// The window's own items, for the name's menu and the way to point.
  let items: WindowItemsState?
  /// The keys row; nil while it doesn't show.
  let keys: KeyRowState?
  /// What stands at the thumb while the person watches a Mac they may control; nil otherwise.
  let watching: WatchingCardState?
  /// Which side of the page it stands on.
  let side: StageStand.Side
  /// How wide More's tray is, over the picture's room.
  let trayWidth: CGFloat
  /// Whether Echo's keyboard is up, which the keys stand on instead.
  let keyboardUp: Bool
  let send: (MobileEvent) -> Void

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
        if let keys, !keyboardUp {
          KeyRail(state: keys, side: side, trayWidth: trayWidth) { send(.keys($0)) }
            .transition(KeyRowEntrance.rising(reduceMotion: false))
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

  // The Mac's name over where it stands, as a menu of the bar's controls and the window's items.
  private var name: some View {
    Menu {
      if let controls = bar.controls {
        ControlsMenuItems(state: controls, modes: false) { send(.main($0)) }
      }
      if let items {
        ViewMenuItems(state: items, pointing: false, send: send)
      }
    } label: {
      VStack(alignment: .leading, spacing: .zero) {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
          Text(bar.name)
            .font(Typography.headline)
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
      }
    }
    .glassEffect(.regular, in: .capsule)
  }

  // That touches stay here, and Take Control under the thumb.
  private func watchingFoot(_ watching: WatchingCardState) -> some View {
    VStack(alignment: .leading, spacing: RailLayout.spacing) {
      Text(watching.detail)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      Button {
        send(.main(.viewer(.control)))
      } label: {
        VStack(spacing: Spacing.xxs) {
          Image(systemName: Self.takeSymbol)
          Text(watching.take)
            .multilineTextAlignment(.center)
        }
        .padding(.vertical, Spacing.s)
      }
      .buttonStyle(.capsule(.primary, .small, fills: true))
    }
  }

  private static let backSymbol = "chevron.backward"
  private static let menuSymbol = "chevron.down"
  private static let takeSymbol = "cursorarrow"
}
