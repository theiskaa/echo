import EchoModel
import SwiftUI

/// Dragging the keys of Customize Keys as the Home Screen's apps are dragged, by the system's own reordering, which
/// comes with iOS 27: a key's tile alone lifts and leaves its place, the others make room under the finger, and let go
/// it settles there. Off the row's keys the row closes up, and a key let go there leaves it. Before iOS 27 the page's
/// ``KeyDrop``s take the keys and tell it of the one held, whose place looks empty while the others shake.
struct KeyReorder: ViewModifier {
  /// The name of the page's own coordinates, in which the system says where the finger is.
  nonisolated static let page = "KeyReorder"

  let state: KeyRowEditorState
  /// The key being dragged, until it has settled.
  @Binding var drag: KeyRowEditorState.Drag?
  /// Whether the finger holds it still. Apart from ``drag``, as the whole page is drawn again for that, and a key lands
  /// smoothly only while little is: 6 ms of work as it is let go, where 14 ms with the page left it unseen for a frame.
  @Binding var isHeld: Bool
  /// Where the row's keys stand, in the page's coordinates.
  @Binding var row: CGRect
  /// How often one of the page's ``KeyDrop``s has told of a key over it.
  @Binding var heard: Int
  let send: (KeyRowEditorEvent) -> Void

  func body(content: Content) -> some View {
    if #available(iOS 27.0, macOS 27.0, *) {
      content
        .coordinateSpace(.named(Self.page))
        .reorderContainer(for: KeyRowEditorState.Slot.self, in: KeyRowEditorState.Shelf.self) { change in
          let next: KeyRowEditorState.Slot.ID? =
            if case .before(let slot) = change.destination.position { slot } else { nil }
          for case .key(let key) in change.sources {
            if let event = drag?.letGo(key, on: change.destination.collectionID, before: next) {
              send(event)
            }
          }
          isHeld = false
        }
        .onDropSessionUpdated { session in
          let dragged = session.localSession?.draggedItemIDs(for: KeyRowEditorState.Slot.ID.self)
          guard case .key(let key) = dragged?.first else {
            return
          }
          switch session.phase {
          case .entering, .active:
            follow(key, isOut: !row.contains(session.location))
          case .exiting, .ended:
            // The last key settles for 0.8 s, and the next may be on its way by then.
            if drag?.key == key {
              drag = nil
            }
          default:
            break
          }
        }
    } else {
      content
        // Once the row has changed and not with it, so the key is in its new place before it is back in sight.
        .task(id: state.parts) { letGo() }
        .task(id: drag == nil) { await listen() }
    }
  }

  private func follow(_ key: KeyRowKey, isOut: Bool) {
    isHeld = true
    guard drag?.key != key || drag?.isOut != isOut else {
      return
    }
    withAnimation(drag == nil ? nil : Motion.strong(Motion.crossFade)) {
      drag = state.lifted(key, isOut: isOut)
    }
  }

  private func letGo() {
    drag = nil
    isHeld = false
  }

  // A key let go where it does nothing tells no KeyDrop so: it counts as let go once none has told of it for a while.
  // The others come to rest then, and the key is back in sight a while later, under the one the system has taken there.
  private func listen() async {
    let silence = Wait(Motion.dragSilence)
    var last = heard
    while drag != nil, await silence.lasts() {
      if heard != last {
        last = heard
      } else if isHeld {
        isHeld = false
      } else {
        withAnimation(Motion.strong(Motion.crossFade)) { drag = nil }
      }
    }
  }
}
