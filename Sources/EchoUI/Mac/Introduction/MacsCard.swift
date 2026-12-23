import SwiftUI

/// The person's other Macs on the introduction's last page: each with Pair, a tick once this Mac opens it, or neither;
/// or, with none yet, that Echo is looking. The list scrolls over what stands at the card's foot, with two Macs always
/// in sight. No button here is Return's.
struct MacsCard: View {
  let devices: MacDevicesState
  /// How wide it stands: in a narrow one the buttons at its foot stand under their words.
  let width: CGFloat
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: 0) {
      Text(devices.heading)
        .font(Typography.headline)
        .foregroundStyle(Colors.label)
        .accessibilityAddTraits(.isHeader)
        .frame(maxWidth: .infinity, minHeight: IntroductionLayout.macsHeading, alignment: .leading)
        .padding(.horizontal, IntroductionLayout.cardInset)
      Divider()
      list
        .frame(
          minHeight: IntroductionLayout.macsLeast,
          idealHeight: IntroductionLayout.macsLeast,
          maxHeight: .infinity
        )
      if let notHere = devices.notHere {
        Divider()
        foot(notHere) {
          if let look = devices.look {
            LookAgainButton(look: look, size: .small) { send(.lookAgain) }
          }
        }
      }
      if let elsewhere = devices.elsewhere {
        Divider()
        foot(elsewhere) {
          if let tailscale = devices.tailscale {
            Button(tailscale.title) { send(.introduction(.settings(tailscale.event))) }
              .buttonStyle(.capsule)
          }
        }
      }
    }
    .frame(width: width)
    .introductionCard()
    .accessibilityElement(children: .contain)
    .accessibilityLabel(devices.heading)
  }

  private var list: some View {
    ZStack {
      if let empty = devices.empty {
        none(empty)
          .transition(.opacity)
      } else {
        ScrollView {
          VStack(spacing: 0) {
            ForEach(devices.macs) { device in
              VStack(spacing: 0) {
                if device.id != devices.macs.first?.id {
                  Divider()
                }
                row(device)
              }
              .transition(Motion.introductionRise(still: reduceMotion))
            }
          }
        }
        .scrollBounceBehavior(.basedOnSize)
      }
    }
    .animation(reduceMotion ? Motion.reduced : Motion.introductionMove, value: devices.macs.map(\.id))
  }

  private func row(_ device: MacDeviceState) -> some View {
    HStack(spacing: Spacing.m) {
      MacRowLabel(
        symbol: device.mac.symbol,
        name: device.mac.name,
        detail: device.mac.detail,
        dot: device.mac.dot?.color,
        isDimmed: device.mac.isDimmed
      )
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      switch device.end {
      case .pair:
        Button(devices.pair) { send(.open(id: device.id)) }
          .buttonStyle(.capsule(.plain, .large))
          .disabled(!device.mac.canPair)
          .accessibilityValue(device.mac.name)
      case .paired:
        // Its row says it is paired.
        OnStatus()
          .transition(MarkEntrance.landing(still: reduceMotion))
      case .none:
        EmptyView()
      }
    }
    .padding(.horizontal, IntroductionLayout.cardInset)
    .frame(minHeight: IntroductionLayout.macsRow)
  }

  private func none(_ empty: IntroductionLine) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: IntroductionLayout.macsLookingGap) {
      Group {
        if devices.isLooking {
          ProgressView()
            .controlSize(.small)
        } else {
          Image(systemName: "wifi.exclamationmark")
            .font(.system(size: IntroductionLayout.macsLookingSymbol))
            .foregroundStyle(.secondary)
        }
      }
      .frame(width: IntroductionLayout.macsLooking)
      .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(empty.title)
          .font(Typography.name)
          .foregroundStyle(Colors.label)
        Text(empty.detail)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
      }
      .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
    }
    .padding(.horizontal, IntroductionLayout.cardInset)
    .frame(maxHeight: .infinity)
    .accessibilityElement(children: .combine)
  }

  private func foot(_ words: String, @ViewBuilder action: () -> some View) -> some View {
    footLayout {
      Text(words)
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
      action()
        .fixedSize()
    }
    .padding(.horizontal, IntroductionLayout.cardInset)
    .padding(.vertical, IntroductionLayout.macsFootInset)
    .frame(minHeight: IntroductionLayout.macsFoot)
  }

  private var footLayout: AnyLayout {
    width < IntroductionLayout.macsFootBeside
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: IntroductionLayout.macsFootInset))
      : AnyLayout(HStackLayout(spacing: Spacing.m))
  }
}

#if DEBUG
  #Preview("Looking, Local Network off, some Macs, and one paired, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.introductionMacs, id: \.name) { sample in
          MacsCard(devices: sample.state, width: IntroductionLayout.drawnHalf) { _ in }
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .padding()
      .background(Colors.card)
    }
  }
#endif
