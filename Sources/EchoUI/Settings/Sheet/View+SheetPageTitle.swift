import SwiftUI

extension View {
  /// Gives a page of a sheet that opens pages its title, in the middle of the system's bar, as Settings' pages have it.
  ///
  /// - Parameter title: The page's title.
  /// - Returns: The page, titled.
  func sheetPageTitle(_ title: String) -> some View {
    navigationTitle(title)
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
  }
}
