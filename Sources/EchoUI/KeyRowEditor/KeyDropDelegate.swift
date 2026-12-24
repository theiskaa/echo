import SwiftUI

/// Takes a key dragged over a ``KeyDrop`` before iOS 27, to move it: the system marks what a drop copies with a plus,
/// and what it moves with nothing. One that does nothing there is turned away, and the system takes it back to its
/// place.
struct KeyDropDelegate: DropDelegate {
  /// Whether a key that does something here is over it.
  @Binding var isTarget: Bool
  /// What a key let go here does, by what its drag carries; nil for nothing.
  let drop: (String) -> KeyRowEditorEvent?
  /// Told of a key over it, by what its drag carries, on every frame.
  let hold: (String) -> Void
  let send: (KeyRowEditorEvent) -> Void

  func dropEntered(info: DropInfo) {
    isTarget = change(info) != nil
  }

  func dropUpdated(info: DropInfo) -> DropProposal? {
    dragged(info)
      .map(hold)
    return DropProposal(operation: isTarget ? .move : .cancel)
  }

  func dropExited(info: DropInfo) {
    isTarget = false
  }

  func performDrop(info: DropInfo) -> Bool {
    isTarget = false
    change(info)
      .map(send)
    return true
  }

  private func change(_ info: DropInfo) -> KeyRowEditorEvent? {
    dragged(info)
      .flatMap(drop)
  }

  private func dragged(_ info: DropInfo) -> String? {
    info.itemProviders(for: [.text])
      .first?
      .suggestedName
  }
}
