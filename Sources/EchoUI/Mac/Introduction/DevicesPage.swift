import SwiftUI

/// The middle of the introduction's last page on the Mac: the person's other Macs, then a code for an iPhone or iPad,
/// which a Mac that nothing can open hasn't, each a small group, and under them what else helps to add one.
struct DevicesPage: View {
  let devices: MacDevicesState
  let send: (MainEvent) -> Void
  @State private var place = LookingPlace()

  var body: some View {
    VStack(spacing: 0) {
      DevicesGroup(heading: devices.heading) {
        if let look = devices.look {
          DevicesLook(look: look) { send(.lookAgain) }
            .transition(Motion.introductionSwap)
        }
      } rows: {
        ForEach(rows) { row in
          IntroductionRow(
            symbol: row.symbol,
            tile: row.tile,
            title: row.title,
            detail: row.detail,
            dot: row.dot?.color,
            isDimmed: row.isDimmed,
            look: .compact
          ) {
            end(of: row)
          }
        }
      }
      .modifier(IntroductionPlace())
      if let phone = devices.phone {
        DevicesGroup(heading: phone.heading) {
          EmptyView()
        } rows: {
          IntroductionRow(
            symbol: phone.symbol,
            tile: phone.tile,
            title: phone.title,
            detail: phone.joined,
            look: .compact
          ) {
            RowButton(title: phone.show) { send(.introduction(.settings(.showPairCode))) }
              .disabled(!phone.isEnabled)
          }
        }
        .modifier(IntroductionPlace())
        .padding(.top, IntroductionLayout.groupGap)
      }
      OtherWays(devices: devices) { send(.introduction(.settings($0))) }
        .modifier(IntroductionPlace())
        .padding(.top, IntroductionLayout.waysGap)
    }
    .onChange(of: devices.rows, initial: true) { _, new in
      place = place.after(new)
    }
  }

  private var rows: [DeviceRow] {
    place.after(devices.rows)
      .placed(devices.rows)
  }

  private func end(of row: DeviceRow) -> some View {
    ZStack(alignment: .trailing) {
      if let mac = row.pairs {
        RowButton(title: devices.pair, isMain: row.isMain) { send(.open(id: mac.id)) }
          .disabled(!mac.canPair)
          .accessibilityValue(mac.name)
          .transition(Motion.introductionSwap)
      }
      if row.isPaired {
        DoneWord(text: devices.paired)
          .transition(Motion.introductionSwap)
      }
    }
  }
}

#if DEBUG
  #Preview("Looking, Local Network off, some Macs, one paired, and only seeing, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xxxl) {
        ForEach(PreviewStates.introductionMacs, id: \.name) { sample in
          DevicesPage(devices: sample.state) { _ in }
        }
      }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
