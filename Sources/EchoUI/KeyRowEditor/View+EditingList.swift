import SwiftUI

extension View {
  /// A list whose rows are always ready to move and remove, in iOS's grouped look on the page's ground, as Settings'
  /// pages stand on it.
  func editingList() -> some View {
    scrollContentBackground(.hidden)
      .background(Palette.page)
      #if os(iOS)
        .listStyle(.insetGrouped)
        .environment(\.editMode, .constant(.active))
      #endif
  }
}
