import SwiftUI

/// The page for adding a Mac on an iPad, and what shows while none is known: Echo's mark in grey, where to get Echo for
/// the Mac with Share, that pairing happens near it, the field for this iPad's name until it first pairs, the Macs
/// found on this network each with Pair, where to turn Local Network on when none is found, and Look Again.
struct AddMacPage: View {
  let page: AddMacPageState
  let send: (MobileEvent) -> Void

  var body: some View {
    VStack(spacing: MainLayout.pageGap) {
      EchoMark(active: false)
        .foregroundStyle(Palette.device)
        .frame(width: MainLayout.pageMark, height: MainLayout.pageMark)
        .accessibilityHidden(true)
      Text(page.title)
        .font(Typography.stateTitle)
        .accessibilityAddTraits(.isHeader)
      Text(page.getEcho)
        .font(Typography.body)
        .lineSpacing(Typography.bodyLeading)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      if let link = page.link {
        ShareLink(page.share, item: link)
          .buttonStyle(.capsule(.plain, .large))
      }
      Text(page.nearby)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, MainLayout.openGap)
      if let naming = page.naming {
        NameField(field: naming, send: send)
      }
      VStack(spacing: MainLayout.rowGap) {
        if page.isLooking {
          LookingRow(title: page.lookingTitle)
        }
        ForEach(page.macs) { mac in
          found(mac)
        }
      }
      if let localNetwork = page.localNetwork {
        Text(localNetwork)
          .font(Typography.small)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
        Button(page.openSettings) { send(.openSystemSettings) }
          .buttonStyle(.capsule(.plain, .large))
      }
      if let lookAgain = page.lookAgain {
        Button(lookAgain) { send(.main(.lookAgain)) }
          .buttonStyle(.capsule(.plain, .large))
      }
    }
    .multilineTextAlignment(.center)
    .pageFrame()
  }

  private func found(_ mac: PanelMac) -> some View {
    HStack(spacing: MainLayout.iconGap) {
      MacRowLabel(symbol: mac.symbol, name: mac.name, detail: mac.detail, dot: mac.dot?.color, isDimmed: mac.isDimmed)
        .frame(maxWidth: .infinity, alignment: .leading)
      Button(page.pair) { send(.main(.open(id: mac.id))) }
        .buttonStyle(.capsule(.primary, .small))
        .disabled(!mac.canOpen)
    }
    .padding(.horizontal, MainLayout.rowInset)
    .frame(height: MainLayout.rowHeight)
  }
}

#if DEBUG
  #Preview("Found, looking, and dark") {
    VStack(spacing: 0) {
      ForEach(PreviewStates.addMacPages, id: \.name) { sample in
        AddMacPage(page: sample.state) { _ in }
          .frame(width: 640, height: 520)
          .background(Palette.card)
        Divider()
      }
      AddMacPage(page: PreviewStates.addMacFound) { _ in }
        .frame(width: 640, height: 520)
        .background(Palette.card)
        .preferredColorScheme(.dark)
    }
  }
#endif
