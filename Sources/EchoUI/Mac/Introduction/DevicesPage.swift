import SwiftUI

/// The middle of the introduction's last page on the Mac: the person's other Macs, then a code for an iPhone or iPad,
/// which a Mac that nothing can open hasn't, each a small group, and under them what else helps to add one.
struct DevicesPage: View {
  let devices: MacDevicesState
  let send: (MainEvent) -> Void

  var body: some View {
    VStack(spacing: 0) {
      DevicesGroup(heading: devices.heading) {
        if let look = devices.look {
          DevicesLook(look: look) { send(.lookAgain) }
            .transition(Motion.introductionSwap)
        }
      } rows: {
        ForEach(devices.rows) { row in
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
          // Offered less than its words need, as where they wrap, a row would close up on them.
          .fixedSize(horizontal: false, vertical: true)
        }
      }
      if let phone = devices.phone {
        DevicesGroup(heading: phone.heading) {
          EmptyView()
        } rows: {
          IntroductionRow(
            symbol: "ipad.and.iphone",
            tile: phone.joined == nil ? .plain : .done,
            title: phone.title,
            detail: phone.joined,
            look: .compact
          ) {
            RowButton(title: phone.show) { send(.introduction(.settings(.showPairCode))) }
              .disabled(!phone.isEnabled)
          }
        }
        .padding(.top, IntroductionLayout.groupGap)
      }
      OtherWays(devices: devices) { send(.introduction(.settings($0))) }
        .padding(.top, IntroductionLayout.waysGap)
    }
  }

  private func end(of row: DeviceRow) -> some View {
    ZStack(alignment: .trailing) {
      if let mac = row.pairs {
        RowButton(title: devices.pair) { send(.open(id: mac.id)) }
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
