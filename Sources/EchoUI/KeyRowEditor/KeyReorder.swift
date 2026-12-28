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
  @Environment(\.layoutNow) private var layoutNow
  // How many drags have settled, and how many of a key on the row iOS has cancelled off the page.
  @State private var settled = 0
  @State private var cancelled = 0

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
            // iOS lands a key where the last frame drawn had room for it: one let go 7 ms after it came to a place flew
            // to the one before, and a second later jumped to its own. Laid out at once, 14 of 14 flung for 0.1 to
            // 0.3 s landed right, on iOS 27.2 in the simulator. Where the page's first drawing after the lift takes
            // more than about 150 ms, iOS itself puts a key flung so quickly back.
            layoutNow()
          case .exiting where drag?.key == key:
            isHeld = false
            // One from Add stays the one dragged, so its name is out of sight until it is back.
            if drag?.group == nil {
              drag = nil
            }
          // The last key settles for 0.8 s, and the next may be on its way by then.
          case .ended where drag?.key == key:
            settled += 1
          default:
            break
          }
        }
        // Once iOS has put the key back and not with it, so a name under Add is out of sight there first and fades in.
        .task(id: settled) { drag = nil }
        .onDragSessionUpdated { session in
          let dragged = session.draggedItemIDs(for: KeyRowEditorState.Slot.ID.self)
          guard case .ended(let operation) = session.phase, case .key(let key) = dragged.first else {
            return
          }
          switch operation {
          case .cancel where drag?.key == key:
            settled += 1
          case .cancel:
            cancelled += 1
          case .move where drag?.key == key && drag?.isLeaving == true:
            // Not yet as it is let go, as the whole page is drawn again for it.
            withAnimation(Motion.strong(Motion.crossFade)) { drag?.isLetGo = true }
          default:
            break
          }
        }
        // Nothing further down takes a key held off the row, so on iOS 27 the page never scrolls away from the row
        // under it.
        .scrollDisabled(isHeld && drag?.isLeaving == true)
        // Off the page iOS shows a key of the row dimmed in its place, and once its drag has ended in full, at once.
        // One from Add it has flown home by then.
        .animation(Motion.strong(Motion.crossFade), value: cancelled)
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

  // A key let go where it does nothing tells no KeyDrop so: what each while without a word of it means decides
  // (``DragSilence``). It is back in sight under the one the system has taken there.
  private func listen() async {
    let silence = Wait(Motion.dragSilence)
    var quiet = DragSilence(heard: heard)
    while drag != nil, await silence.lasts() {
      switch quiet.lasted(heard: heard, isHeld: isHeld) {
      case .stillDragged:
        break
      case .letsGo:
        isHeld = false
      case .shows:
        withAnimation(Motion.strong(Motion.crossFade)) { drag = nil }
      }
    }
  }
}
