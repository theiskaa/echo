/// What a key in a middle of the keys row that scrolls tells the middle of its touch, whose press waits
/// (``KeyRowTouch``): the finger landing, staying still past a hold, lifting on the key, or the touch ending with no
/// lift.
struct KeyRowWaiting {
  /// A finger landed on the key.
  let land: (KeyRowKey) -> Void
  /// The finger stayed still past a hold.
  let stay: () -> Void
  /// The finger lifted on the key.
  let lift: () -> Void
  /// The touch ended with no lift: the scroll took it, or the system.
  let end: () -> Void
}
