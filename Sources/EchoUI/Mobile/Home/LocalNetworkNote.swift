import SwiftUI

/// That Local Network is off for Echo, a sentence in a group of its own over Open Settings, which opens Echo's page in
/// the system's Settings: the same on the home, on a Mac's page and on the page for adding a Mac.
struct LocalNetworkNote: View {
  let note: LocalNetworkNoteState
  /// What it stands on; nil for a list's card.
  var ground: Color?
  let send: (MobileEvent) -> Void

  var body: some View {
    FormGroup(look: .sheet, ground: ground) {
      NoteRow(
        text: note.text,
        action: FormAction(title: note.openSettings) { send(.openSystemSettings) },
        isPrimary: note.isPrimary
      )
    }
    .fixedSize(horizontal: false, vertical: true)
  }
}

#if DEBUG
  #Preview("With something else to do, and as the one thing to do, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        LocalNetworkNote(note: PreviewStates.localNetworkOff) { _ in }
        LocalNetworkNote(note: PreviewStates.localNetworkOffMain) { _ in }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
