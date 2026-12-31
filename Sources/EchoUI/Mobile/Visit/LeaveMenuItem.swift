import SwiftUI

/// Disconnect, last in the menu of the visit's controls and in a section of its own, where the bar has no room for its
/// word (``MobileBarLayout/Leave/menu``).
struct LeaveMenuItem: View {
  /// "Disconnect"; nil for nothing.
  let title: String?
  let leave: () -> Void

  var body: some View {
    if let title {
      Section {
        Button(title, systemImage: MobileBarLayout.leaveSymbol, action: leave)
      }
    }
  }
}

#if DEBUG
  #Preview("Last in a menu") {
    Menu("View") {
      Button("Show Stats") {}
      LeaveMenuItem(title: "Disconnect") {}
    }
    .padding()
  }
#endif
