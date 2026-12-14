import SwiftUI

/// One of a sidebar's rows as a button on its capsule, selected while its page shows: the main window's, or Settings'
/// at a height and inset of their own, chosen in the accent with its words in white while the window is in front.
/// VoiceOver reads its words as the button's, and says whether it is selected.
struct SidebarRow<Content: View>: View {
  let isSelected: Bool
  /// The row's height, or the least it takes where rows grow with their words.
  var height = MainLayout.rowHeight
  /// Its content's inset inside the capsule.
  var inset = MainLayout.rowInset
  /// Its highlight's corners; nil for a capsule at the row's height.
  var corner: CGFloat?
  /// How it is drawn while chosen.
  var selection = RowSelection.raised
  let choose: () -> Void
  @ViewBuilder let content: Content
  @Environment(\.appearsActive) private var appearsActive

  var body: some View {
    Button(action: choose) {
      words
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, inset)
        .controlHeight(height)
    }
    .buttonStyle(PillRowStyle(isSelected: isSelected, selection: selection, outline: outline))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  // Its content, in white while chosen in the accent.
  @ViewBuilder private var words: some View {
    if selection == .accent {
      content
        .foregroundStyle(isSelected && appearsActive ? Palette.onAccent : Color.primary)
    } else {
      content
    }
  }

  // A capsule at the row's height unless it has corners of its own. Where its words grow the row taller, it keeps the
  // corners of that height, so they stay clear of its round ends rather than it rounding into a ball.
  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: corner ?? height / 2, style: .continuous)
  }
}

#if DEBUG
  #Preview("Selected and not, light and dark") {
    LightAndDark {
      VStack(spacing: MainLayout.rowGap) {
        SidebarRow(isSelected: true) {
        } content: {
          Text(String("Studio"))
        }
        SidebarRow(isSelected: false) {
        } content: {
          Text(String("isswork"))
        }
      }
      .padding(MainLayout.sidebarInset)
      .frame(width: MainLayout.sidebarWidth)
      .background(Palette.groundRecessed)
    }
  }
#endif
