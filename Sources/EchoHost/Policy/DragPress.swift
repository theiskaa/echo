/// The viewer's primary press, as a drag on this Mac may begin under it: noted with the drag pasteboard's change count
/// as the button goes down, and forgotten as it goes up, as everything is let go, or once input stops being taken, so a
/// drag the person then makes at this Mac's own mouse is never taken for one begun under it. It counts only while this
/// Mac posted that very press and still holds it, so one refused, or let go of here, never is. It is good for one
/// offer.
struct DragPress {
  // The drag pasteboard's change count at the press, how many times input had stopped being taken then, and the
  // press's number among the primary presses posted this session.
  private var noted: (count: Int, stops: Int, number: Int)?

  /// The button went down.
  ///
  /// - Parameters:
  ///   - count: The drag pasteboard's change count now.
  ///   - stops: How many times input has stopped being taken.
  ///   - number: The press's number among the primary presses posted this session, from 1.
  mutating func down(count: Int, stops: Int, number: Int) {
    noted = (count, stops, number)
  }

  /// The button went up, or everything was let go.
  mutating func up() {
    noted = nil
  }

  /// The count a drag must differ from to have begun under the press, as the press leaves the picture; nil when there
  /// is no press, input stopped being taken since it was made, or this Mac doesn't hold it.
  ///
  /// - Parameters:
  ///   - stops: How many times input has stopped being taken.
  ///   - held: The number of the press this Mac posted and still holds, as ``Posting/pressed`` says.
  /// - Returns: The count at the press.
  func pressed(stops: Int, held: Int?) -> Int? {
    guard let noted, noted.stops == stops, noted.number == held else {
      return nil
    }
    return noted.count
  }

  /// A drag was offered under the press: no other is.
  mutating func offered() {
    noted = nil
  }
}
