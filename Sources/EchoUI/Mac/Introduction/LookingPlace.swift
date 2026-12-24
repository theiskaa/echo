/// Which row has the place of the one that says Echo looks for a Mac: the first there once that one went. To the list
/// the two are one row, whose words fade to the new ones while nothing moves; every other row is its own, so a Mac that
/// goes fades out and the rest close up. Pure.
struct LookingPlace: Equatable {
  /// What the row that says Echo looks is to the list.
  static let id = "looking"

  // The row that has the place, by an identity of its own; nil while none does.
  private var holder: String?

  /// The place once the list has these rows; the same where it has them already.
  ///
  /// - Parameter rows: The rows, each by an identity of its own.
  /// - Returns: The place.
  func after(_ rows: [DeviceRow]) -> LookingPlace {
    let ids = rows.map(\.id)
    var place = self
    if ids.contains(Self.id) {
      place.holder = Self.id
    } else if holder == Self.id {
      place.holder = ids.first
    } else if let holder, !ids.contains(holder) {
      place.holder = nil
    }
    return place
  }

  /// The rows as the list knows them.
  ///
  /// - Parameter rows: The rows, each by an identity of its own.
  /// - Returns: The same rows, the one that has the place with its identity.
  func placed(_ rows: [DeviceRow]) -> [DeviceRow] {
    rows.map { row in
      var row = row
      row.id = row.id == holder ? Self.id : row.id
      return row
    }
  }
}
