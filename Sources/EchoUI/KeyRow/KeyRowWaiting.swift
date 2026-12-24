import SwiftUI

/// What a key in a middle of the keys row that scrolls tells the middle of its touch, whose press waits
/// (``KeyRowTouch``): the finger landing, staying still past a hold, lifting on the key, or the touch ending with no
/// lift; and on ⌘, what its slide told. Each carries the key, as every key's touch is its own.
struct KeyRowWaiting {
  /// A finger landed on the key.
  let land: (KeyRowKey) -> Void
  /// The finger stayed still past a hold.
  let stay: (KeyRowKey) -> Void
  /// The finger lifted on the key. It says whether another finger stays on one there.
  let lift: (KeyRowKey) -> Bool
  /// The touch ended with no lift: the scroll took it, or the system.
  let end: (KeyRowKey) -> Void
  /// On ⌘, what its slide told (``KeyRowSlideFeed``).
  let slide: (KeyRowKey, KeyRowSlideChange) -> Void
}
