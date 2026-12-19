/// A setting asked of a stream more than once, whose answers may come in another order than the asks: it holds the
/// setting of the newest ask answered, as the stream ends up with the last one asked, so an older answer that comes
/// late never takes the place of a newer one.
struct LatestAsked<Value> {
  /// The setting of the newest ask answered so far.
  private(set) var value: Value
  private var asked: UInt64 = 0
  private var answered: UInt64 = 0

  /// Starts with a setting the stream already has.
  ///
  /// - Parameter value: The setting.
  init(_ value: Value) {
    self.value = value
  }

  /// Another setting is about to be asked for.
  ///
  /// - Returns: The ask's place in line, for ``answered(_:asked:)``.
  mutating func ask() -> UInt64 {
    asked += 1
    return asked
  }

  /// The stream took a setting asked for in this place in line.
  ///
  /// - Parameters:
  ///   - value: The setting.
  ///   - ask: Its place in line, from ``ask()``.
  mutating func answered(_ value: Value, asked ask: UInt64) {
    guard ask > answered else {
      return
    }
    answered = ask
    self.value = value
  }
}
