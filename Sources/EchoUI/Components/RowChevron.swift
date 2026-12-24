import SwiftUI

/// The chevron at the end of a row that opens something, as a list's row on iOS has it: quiet, and nothing VoiceOver
/// reads, since the row is a button already.
struct RowChevron: View {
  var body: some View {
    Image(systemName: "chevron.right")
      .font(Typography.chevron)
      .foregroundStyle(.tertiary)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("At a row's end, light and dark") {
    LightAndDark {
      FormGroup(look: .sheet, rowsLead: .nothing) {
        FormRow(title: PreviewStates.macLinks.rename) {
          RowChevron()
        }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
