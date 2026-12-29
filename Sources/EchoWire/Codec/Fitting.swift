/// How much of a list goes in one message: the first of its items, as many as may and as fit in the bytes left.
enum Fitting {
  /// The items that go.
  ///
  /// - Parameters:
  ///   - most: The most items.
  ///   - items: The list.
  ///   - room: The bytes left, less what the items take after.
  ///   - size: The bytes an item takes.
  /// - Returns: The first items, up to the first that doesn't fit.
  static func first<Item>(
    _ most: Int,
    of items: [Item],
    into room: inout Int,
    size: (Item) -> Int
  ) -> ArraySlice<Item> {
    var count = 0
    for item in items.prefix(most) {
      let bytes = size(item)
      guard bytes <= room else {
        break
      }
      room -= bytes
      count += 1
    }
    return items.prefix(count)
  }
}
