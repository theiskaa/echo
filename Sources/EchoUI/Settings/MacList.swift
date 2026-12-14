import SwiftUI

/// One of Macs' lists as a group, in the Mac's Settings' look unless told another: a row for each Mac, as the view
/// given draws it; what the list says when it has none; and what it means, under it. In the Mac's Settings a row is
/// the Mac with Forget (``RememberedMacRow``); on iOS it opens the Mac's page.
struct MacList<Row: View>: View {
  let list: MacListState
  /// The look its group is drawn in.
  var look = FormLook.card
  /// A Mac's row.
  @ViewBuilder let row: (RememberedMac) -> Row

  var body: some View {
    FormGroup(title: list.title, footnote: list.footnote, look: look) {
      if list.macs.isEmpty {
        NoteRow(text: list.empty)
      }
      ForEach(list.macs) { mac in
        row(mac)
      }
    }
  }
}

extension MacList where Row == RememberedMacRow {
  /// A list whose rows have Forget where a Mac can be forgotten, and Sound where it may be let hear this Mac.
  ///
  /// - Parameters:
  ///   - list: The list.
  ///   - forget: "Forget".
  ///   - hear: Receives a Mac's row and whether it may hear this Mac, as Sound is switched.
  ///   - ask: Receives the Mac Forget was clicked for, which asks before it is forgotten.
  init(
    list: MacListState,
    forget: String,
    hear: @escaping (String, Bool) -> Void = { _, _ in },
    ask: @escaping (RememberedMac) -> Void
  ) {
    self.init(list: list) { mac in
      RememberedMacRow(mac: mac, forget: forget, ask: ask, hear: hear)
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
    .background(Palette.settingsPane)
  }
#endif
