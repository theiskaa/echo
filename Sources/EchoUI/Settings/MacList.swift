import SwiftUI

/// One of Macs' lists as a group, in the Mac's Settings' look unless told another: a row for each Mac, as the view
/// given draws it; what the list says when it has none; the rows given for its foot, if any, as iOS ends a list with
/// the row that adds to it; and what it means, under it. In the Mac's Settings a row is the Mac with Forget
/// (``RememberedMacRow``); on iOS it opens the Mac's page, and Add a Mac… is the foot.
struct MacList<Row: View, Foot: View>: View {
  let list: MacListState
  /// The look its group is drawn in.
  var look = FormLook.card
  /// A Mac's row.
  @ViewBuilder let row: (RememberedMac) -> Row
  /// The rows after the Macs, in the same group.
  @ViewBuilder let foot: () -> Foot

  var body: some View {
    FormGroup(title: list.title, footnote: list.footnote, look: look) {
      if list.macs.isEmpty {
        NoteRow(text: list.empty)
      }
      ForEach(list.macs) { mac in
        row(mac)
      }
      foot()
    }
  }
}

extension MacList where Foot == EmptyView {
  /// A list that ends with its Macs.
  ///
  /// - Parameters:
  ///   - list: The list.
  ///   - look: The look its group is drawn in.
  ///   - row: A Mac's row.
  init(list: MacListState, look: FormLook = .card, @ViewBuilder row: @escaping (RememberedMac) -> Row) {
    self.init(list: list, look: look, row: row) { EmptyView() }
  }
}

extension MacList where Row == RememberedMacRow, Foot == EmptyView {
  /// A list whose rows have Forget where a Mac can be forgotten, Sound where it may be let hear this Mac, and Unlock
  /// where it may be let unlock this Mac.
  ///
  /// - Parameters:
  ///   - list: The list.
  ///   - forget: "Forget".
  ///   - hear: Receives a Mac's row and whether it may hear this Mac, as Sound is switched.
  ///   - unlock: Receives a Mac's row and whether it may unlock this Mac, as Unlock is switched.
  ///   - ask: Receives the Mac Forget was clicked for, which asks before it is forgotten.
  init(
    list: MacListState,
    forget: String,
    hear: @escaping (String, Bool) -> Void = { _, _ in },
    unlock: @escaping (String, Bool) -> Void = { _, _ in },
    ask: @escaping (RememberedMac) -> Void
  ) {
    self.init(list: list) { mac in
      RememberedMacRow(mac: mac, forget: forget, ask: ask, hear: hear, unlock: unlock)
    }
  }
}

#if DEBUG
  #Preview("With a Mac, and empty") {
    VStack(spacing: Spacing.l) {
      MacList(list: PreviewStates.settingsMacs.allowed, forget: PreviewStates.settingsMacs.forget) { _ in }
      MacList(list: PreviewStates.settingsNoMacs.allowed, forget: PreviewStates.settingsMacs.forget) { _ in }
    }
    .padding()
    .frame(width: SettingsLayout.column)
    .background(Colors.settingsPane)
  }
#endif
