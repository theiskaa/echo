import SwiftUI

/// A count in a soft capsule at a row's end, where the row says how many it holds, as the paired Macs on Settings'
/// first page on iOS.
struct CountBadge: View {
  /// The count, written.
  let count: String

  var body: some View {
    Text(count)
      .font(Typography.badge)
      .foregroundStyle(.secondary)
      .padding(MobileLayout.badgeInset)
      .background(Palette.fill, in: Capsule())
  }
}

#if DEBUG
  #Preview("One and twelve, light and dark") {
    HStack(spacing: Spacing.l) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        HStack(spacing: Spacing.s) {
          CountBadge(count: "1")
          CountBadge(count: "12")
        }
        .padding(Spacing.l)
        .background(Palette.card)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
