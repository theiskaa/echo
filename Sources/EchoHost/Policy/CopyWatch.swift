import EchoWire

/// When a copy made here is read for an iPhone or iPad that holds this Mac, as it is made rather than at the let go:
/// the person there may leave Echo for another app without giving control back, and leaving pauses the visit, so a
/// copy kept for the let go would never reach them. The clipboard's change count is looked at every ``every`` while
/// the viewer holds this Mac, and read once it stood still from one look to the next, so copies made in quick
/// succession are read once, the newest; and each count only once. A Mac viewer pastes on its own Mac after it lets go,
/// so its copies wait for that. Pure.
struct CopyWatch {
  /// How long between looks at the clipboard's change count: a copy is read 100–200 ms after it was made, as early in
  /// the second or so a person takes to leave Echo as the look costs nothing for: one read of a count. Not measured.
  static let every = Duration.milliseconds(100)

  // The count at the look before, and the count last read.
  private var last: Int?
  private var read: Int?

  /// Whether a viewer of this kind is sent each copy as it is made: an iPhone or iPad, never a Mac.
  ///
  /// - Parameter device: What kind of device the viewer is.
  /// - Returns: Whether it is.
  static func watches(_ device: ViewerKind) -> Bool {
    switch device {
    case .mac: false
    case .iPhone, .iPad: true
    }
  }

  /// A look found this count: whether the clipboard is read now, as it stood still since the look before and wasn't
  /// read at this count yet.
  ///
  /// - Parameter count: The clipboard's change count now.
  /// - Returns: Whether to read it.
  mutating func looked(at count: Int) -> Bool {
    defer { last = count }
    guard count == last, count != read else {
      return false
    }
    read = count
    return true
  }
}
