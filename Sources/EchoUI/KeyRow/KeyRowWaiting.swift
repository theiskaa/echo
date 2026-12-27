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

extension KeyRowWaiting {
  /// What a middle that scrolls does with its keys' touches: it keeps them, and sends what they press.
  ///
  /// - Parameters:
  ///   - touch: Its keys' touches.
  ///   - phase: Where it is in its scroll, read as a finger lands and lifts.
  ///   - panel: Whether the panel of the Mac's commands is open.
  ///   - send: What the presses are sent to.
  init(
    touch: Binding<KeyRowTouch>,
    phase: Binding<ScrollPhase>,
    panel: Bool,
    send: @escaping (KeyRowEvent) -> Void
  ) {
    self.init(
      land: { key in
        touch.wrappedValue.land(key, moving: phase.wrappedValue != .idle)
          .forEach(send)
      },
      stay: { key in
        touch.wrappedValue.stayed(key)
          .forEach(send)
      },
      lift: { key in
        touch.wrappedValue.lift(key, moving: phase.wrappedValue != .idle)
          .forEach(send)
        return !touch.wrappedValue.phases.isEmpty
      },
      end: { key in
        touch.wrappedValue.end(key, panel: panel)
          .forEach(send)
      },
      slide: { key, change in
        touch.wrappedValue.slide(key, change)
          .forEach(send)
      }
    )
  }
}
