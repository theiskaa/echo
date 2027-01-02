import SwiftUI

/// Whether the home or the page is in front in a window one column wide, and whether the status bar is hidden, in the
/// order the two change where the clock shares the bar's row, as on a folded iPhone Duo: the system lays the bar out as
/// a page starts to slide and again only once it has slid. So a page's bar is laid out for the room the clock leaves it
/// while the clock still goes, and the first page of all, before that room was seen, waits until the clock is gone; and
/// on the way back the clock stays hidden until the page has gone, as it lay on the bar's words and buttons all the
/// way. It keeps where the clock begins in that row, as the home's bar ends there whether the clock shows or not. This
/// alone says both; what hides the status bar says so in ``Asked/hides``. Pure.
struct PageTurn: Equatable {
  /// What is asked of the window.
  struct Asked: Equatable {
    /// Whether it is one column wide.
    let oneColumn: Bool
    /// Whether the home or the page is to be in front.
    let front: MobileFront
    /// Whether what is in front hides the status bar, as a visit does (``StatusBarRule``).
    let hides: Bool
  }

  /// What the window waits for, never for longer than it may (``gaveUp(on:)``).
  enum Waiting {
    /// The clock to leave the bar's row, before the page comes.
    case clockGoing
    /// The clock to come to a row nobody saw it in, before the home's buttons stand beside it.
    case clockComing
    /// The page to have slid away, before the clock comes back.
    case pageLeaving

    /// The most it waits.
    var limit: Duration {
      switch self {
      case .clockGoing, .clockComing: Motion.clockTurnsWithin
      case .pageLeaving: Motion.pageLeavesWithin
      }
    }
  }

  /// The clock's room in the row of the home's bar.
  struct ClockRoom: Equatable {
    /// The bar's width.
    let bar: CGFloat
    /// Where the clock begins across it, shown or hidden; nil until it was seen there, as in a window that opened on a
    /// visit.
    let begins: CGFloat?
    /// What the bar keeps free at its end for the clock while that is hidden; none while the clock takes it itself.
    let free: CGFloat

    /// What the bar gives the row, beside the clock's room as the row knows it: the two change a moment apart, and the
    /// row is measured anew as either does.
    struct Given: Equatable {
      /// The width the bar gives.
      let width: CGFloat
      /// The clock's room.
      let clock: ClockRoom

      /// The row's width up to the clock; nil while the two don't agree yet, or nobody knows where the clock begins.
      var row: CGFloat? {
        guard let begins = clock.begins else {
          return nil
        }
        let row = width > begins ? width - clock.free : width
        return row <= begins ? row : nil
      }
    }
  }

  /// Whether the status bar was hidden when the window was last followed.
  private(set) var isHidden = false
  // Whether the page was in front then.
  private var isIn = false
  // Whether the page is in sight, as it is until it has slid away.
  private var pageInSight = false
  // The bar's room, which ends where the clock begins while that shows in the bar's row, and at a camera there while it
  // is hidden.
  private var room = BarRoom(width: .zero, reserved: [])
  // The bar's room with the clock in its row, or up to a camera there once the clock didn't come beside it; nil before
  // either, and where the clock has a row of its own.
  private var besideClock: BarRoom?
  // The bar's room with that clock hidden; nil before it was seen so.
  private var clockless: BarRoom?

  /// Whether the status bar is hidden.
  ///
  /// - Parameter asked: What is asked of the window.
  /// - Returns: Whether it is.
  func hides(_ asked: Asked) -> Bool {
    asked.hides || pageLeaves(for: asked)
  }

  /// Which of the two is in front.
  ///
  /// - Parameter asked: What is asked of the window.
  /// - Returns: The one to be in front, but the home while the page waits for the clock (``Waiting/clockGoing``).
  func front(for asked: Asked) -> MobileFront {
    waiting(for: asked) == .clockGoing ? .list : asked.front
  }

  /// What the window waits for.
  ///
  /// - Parameter asked: What is asked of the window.
  /// - Returns: What it waits for; nil while it stands as asked. Never the clock to go once the page was in front, as
  ///   in a window that opened on it.
  func waiting(for asked: Asked) -> Waiting? {
    if asked.front == .page, !isIn, clockGoes(for: asked), clockless?.width != room.width {
      return .clockGoing
    }
    if pageLeaves(for: asked) {
      return .pageLeaving
    }
    return !asked.hides && sharesRow(for: asked) && clock(for: asked) == nil ? .clockComing : nil
  }

  /// What was waited for didn't happen in time: the page comes with the clock where it is; the home's bar ends where
  /// its row does, as with no clock on a device on its side; or the clock comes back though nobody said that the page
  /// has gone.
  ///
  /// - Parameter waiting: What it was.
  mutating func gaveUp(on waiting: Waiting) {
    switch waiting {
    case .clockGoing:
      isIn = true
      // What stays there, as a camera with no clock beside it, holds no later page back.
      clockless = room
    case .clockComing: besideClock = room
    case .pageLeaving: isHidden = false
    }
  }

  /// The room of the page's bar, where the clock shares its row: without the clock from the moment that is asked to go.
  ///
  /// - Parameter asked: What is asked of the window.
  /// - Returns: The room; nil where the clock isn't in that row.
  func pageRoom(for asked: Asked) -> BarRoom? {
    guard sharesRow(for: asked) else {
      return nil
    }
    guard clockGoes(for: asked), let clockless, clockless.width == room.width else {
      return room
    }
    return clockless
  }

  /// The clock's room in the row of the home's bar, so what the bar holds ends where the clock begins, shown or hidden.
  ///
  /// - Parameter asked: What is asked of the window.
  /// - Returns: The room; nil where the clock isn't in that row.
  func clockRoom(for asked: Asked) -> ClockRoom? {
    guard sharesRow(for: asked) else {
      return nil
    }
    let begins = clock(for: asked)
    return ClockRoom(
      bar: room.width,
      begins: begins,
      free: max(.zero, room.clear - (begins ?? room.clear))
    )
  }

  /// The bar's room was measured anew.
  ///
  /// - Parameters:
  ///   - room: The room.
  ///   - asked: What is asked of the window.
  mutating func measured(_ room: BarRoom, for asked: Asked) {
    self.room = room
    if !isHidden, !asked.hides {
      besideClock = room.end == nil ? nil : room
    } else if let clock = clock(for: asked), clock != room.end {
      clockless = room
    }
    follow(asked)
  }

  /// The page came into sight, or has slid away.
  ///
  /// - Parameters:
  ///   - inSight: Whether it is in sight.
  ///   - asked: What is asked of the window.
  mutating func page(inSight: Bool, for asked: Asked) {
    pageInSight = inSight
    follow(asked)
  }

  /// Follows what is asked of the window as it changes.
  ///
  /// - Parameter asked: What is asked now.
  mutating func follow(_ asked: Asked) {
    isIn = front(for: asked) == .page
    isHidden = hides(asked)
  }

  // Whether the page slides away with the clock still hidden.
  private func pageLeaves(for asked: Asked) -> Bool {
    isHidden && asked.front == .list && pageInSight && sharesRow(for: asked)
  }

  // Whether the clock is asked to hide and is still in the bar's row.
  private func clockGoes(for asked: Asked) -> Bool {
    asked.hides && room.end != nil && clock(for: asked) == room.end
  }

  // Whether the clock stands in the bar's row as it shows: it was seen there, or the row ends at a camera, as the clock
  // stands beside one.
  private func sharesRow(for asked: Asked) -> Bool {
    asked.oneColumn && (clock(for: asked) != nil || room.end != nil)
  }

  // Where the clock begins in the bar's row, shown or hidden; nil where it was never seen there.
  private func clock(for asked: Asked) -> CGFloat? {
    asked.oneColumn && besideClock?.width == room.width ? besideClock?.end : nil
  }
}
