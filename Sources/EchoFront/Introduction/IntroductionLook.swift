import EchoLink

/// When Echo looks for Macs next while the introduction's last page shows: once as the page comes, then again and
/// again until a Mac is found, and never while there is a reason to hold. Pure.
package struct IntroductionLook: Equatable, Sendable {
  /// 450 ms: the page is there to read before the system's Local Network question comes over it, as the page's own
  /// move, a spring of 500 ms, has all but settled by then.
  package static let first = Duration.milliseconds(450)
  /// 3 s between looks: a look itself listens for about 1.5 s, so a Mac whose sharing was just turned on shows within
  /// 5 s. The one exception to "no polling while nothing is connected", only on this page and only while it is what
  /// is in front.
  package static let again = Duration.seconds(3)
  /// 4 s for a launch's first look, more than twice the 1.5 s one listens for: Local Network holds it for up to 20 s,
  /// as its question may be up. The question takes Echo out of front, so one still held after this long in front waits
  /// for an answer given before, and the look after it says at once that Local Network is off.
  package static let held = Duration.seconds(4)

  /// Whether the introduction's last page shows.
  package var onLastPage: Bool
  /// Whether Echo is in front: the Mac's window key and its person there, or the iOS scene active.
  package var inFront: Bool
  /// Whether something is over the page, as Settings or the splash, so nothing found would show.
  package var isCovered: Bool
  /// Whether a visit is open that a look wouldn't help.
  package var visiting: Bool
  /// Whether a look is under way.
  package var looking: Bool
  /// Whether Local Network may hold that look, as only the launch's first, while it has heard no Mac.
  package var mayBeHeld: Bool
  /// Whether the page's list has a row, of any kind, and no Mac a visit found nobody at is left to look for again.
  package var found: Bool
  /// Whether this rule has started a look since the page came, or since Echo came back in front.
  package var lookedHere: Bool
  /// How the last look went; nil before the first.
  package var last: NearbyLook.Browse?

  /// Creates the facts the rule goes by.
  package init(
    onLastPage: Bool,
    inFront: Bool,
    isCovered: Bool = false,
    visiting: Bool,
    looking: Bool,
    mayBeHeld: Bool = false,
    found: Bool,
    lookedHere: Bool,
    last: NearbyLook.Browse?
  ) {
    self.onLastPage = onLastPage
    self.inFront = inFront
    self.isCovered = isCovered
    self.visiting = visiting
    self.looking = looking
    self.mayBeHeld = mayBeHeld
    self.found = found
    self.lookedHere = lookedHere
    self.last = last
  }

  /// The wait before the next look, or before one that may be held is stopped; nil for none.
  package var wait: Duration? {
    guard onLastPage, inFront, !isCovered, !visiting else {
      return nil
    }
    guard !looking else {
      return mayBeHeld ? Self.held : nil
    }
    guard lookedHere, last != .held else {
      return Self.first
    }
    return found ? nil : Self.again
  }
}
