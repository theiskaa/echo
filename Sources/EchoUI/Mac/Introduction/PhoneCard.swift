import SwiftUI

/// The card that shows a code to an iPhone or iPad on the introduction's last page: the two, drawn, where there is
/// room, and Show Code, with the one paired last ticked over it. Show Code is never Return's.
struct PhoneCard: View {
  let phone: PairCodeRowState
  /// The device paired last, by name.
  let joined: String?
  /// What VoiceOver says after its name.
  let paired: String
  /// How wide it stands, which its picture is drawn smaller for in a narrow one.
  let width: CGFloat
  let showsPicture: Bool
  let send: (SettingsEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: 0) {
      if showsPicture {
        HStack(alignment: .bottom, spacing: IntroductionLayout.codeDevicesGap * scale) {
          DrawnVisitor.iPad(width: IntroductionLayout.codePad * scale)
          DrawnVisitor.iPhone(width: IntroductionLayout.codePhone * scale)
        }
        .padding(.bottom, IntroductionLayout.phonePictureGap)
      }
      Text(phone.title)
        .font(Typography.headline)
        .foregroundStyle(Colors.label)
      Text(phone.detail)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .padding(.top, IntroductionLayout.phoneLineGap)
      if let joined {
        OnStatus(text: joined)
          .accessibilityElement(children: .combine)
          .accessibilityValue(paired)
          .padding(.top, Spacing.s)
          .transition(MarkEntrance.landing(still: reduceMotion))
      }
      Button(phone.show) { send(.showPairCode) }
        .buttonStyle(.capsule(.plain, .large))
        .disabled(!phone.isEnabled)
        .padding(.top, IntroductionLayout.phoneButtonGap)
    }
    .animation(reduceMotion ? Motion.reduced : Motion.introductionMove, value: joined)
    .multilineTextAlignment(.center)
    .fixedSize(horizontal: false, vertical: true)
    .padding(IntroductionLayout.cardInset)
    .frame(width: width)
    .frame(maxHeight: .infinity)
    .introductionCard()
    .accessibilityElement(children: .contain)
    .accessibilityLabel(phone.title)
  }

  private var scale: CGFloat {
    min(1, width / IntroductionLayout.drawnHalf)
  }
}

#if DEBUG
  #Preview("With nothing paired, and with a device paired, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([PreviewStates.introductionDevices, PreviewStates.introductionPaired], id: \.joined) { devices in
          if let phone = devices.phone {
            PhoneCard(
              phone: phone,
              joined: devices.joined,
              paired: devices.paired,
              width: IntroductionLayout.drawnHalf,
              showsPicture: true
            ) { _ in }
          }
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .padding()
      .background(Colors.card)
    }
  }
#endif
