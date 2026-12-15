import SwiftUI

/// What a key in a middle of the keys row that scrolls tells the middle of its touch, whose press waits
/// (``KeyRowTouch``): the finger landing, staying still past a hold, lifting on the key, or the touch ending with no
/// lift; and on ⌘, where the finger slides and the slide's end. Each carries the key, as every key's touch is its own.
struct KeyRowWaiting {
  /// A finger landed on the key.
  let land: (KeyRowKey) -> Void
  /// The finger stayed still past a hold.
  let stay: (KeyRowKey) -> Void
  /// The finger lifted on the key.
  let lift: (KeyRowKey) -> Void
  /// The touch ended with no lift: the scroll took it, or the system.
  let end: (KeyRowKey) -> Void
  /// The finger moved: where it is, in the row's room.
  let slide: (KeyRowKey, CGPoint) -> Void
  /// The slide ended: whether the finger lifted, rather than the system taking it.
  let slid: (KeyRowKey, Bool) -> Void
}
