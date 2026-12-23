import SwiftUI

/// Keeps the note a files card stands under while the card shows, so the card stays where it came until it goes: as the
/// note over it is put away, nothing comes under the finger that did it.
struct KeptNote: ViewModifier {
  /// The note that shows; nil for none.
  let note: NoteCardState?
  /// Whether the files card shows.
  let files: Bool
  /// The note whose room is kept: the one that shows, or while the files card does, the last that did.
  @Binding var kept: NoteCardState?

  func body(content: Content) -> some View {
    content
      .onChange(of: note, initial: true) { _, now in
        kept = now ?? (files ? kept : nil)
      }
      .onChange(of: files) { _, shows in
        kept = shows ? kept : note
      }
  }
}
