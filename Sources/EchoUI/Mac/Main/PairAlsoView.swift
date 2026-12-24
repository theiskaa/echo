import SwiftUI

/// What the pair page offers under adding a Mac, as two rows: this Mac with the switch that shares it, and an iPhone
/// with Show Code.
struct PairAlsoView: View {
  let also: PairAlsoState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    FormGroup(title: also.heading, look: .card, titleLook: .page, rowsLead: .device) {
      SwitchRow(row: also.share, isDevice: true) { send(.panel(.share($0))) }
      FormRow(symbol: also.code.symbol, isDevice: true, title: also.code.title, detail: also.code.detail) {
        Button(also.code.show) { send(.showCode) }
          .buttonStyle(.capsule)
          .disabled(!also.code.isEnabled)
      }
    }
  }
}

#if DEBUG
  #Preview("Not shared and shared, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xl) {
        PairAlsoView(also: PreviewStates.pairAlso) { _ in }
        PairAlsoView(also: PreviewStates.pairAlsoShared) { _ in }
      }
      .padding(Spacing.xxl)
      .frame(width: MainLayout.pairPageWidth)
      .background(Colors.card)
    }
  }
#endif
