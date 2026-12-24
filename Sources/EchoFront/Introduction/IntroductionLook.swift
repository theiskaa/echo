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
  /// Whether the page's list has a row, of any kind, and no Mac a visit found nobody at is left to look for again.
  package var found: Bool
  /// Whether this rule has started a look since the page came, or since Echo came back in front.
  package var lookedHere: Bool
  /// Whether Tailscale is installed here, on a Mac: a look then asks it too. iOS can't list its devices, so false.
  package var hasTailscale: Bool
  /// How the last look went; nil before the first.
  package var last: NearbyLook.Browse?

  /// Creates the facts the rule goes by.
  package init(
    onLastPage: Bool,
    inFront: Bool,
    isCovered: Bool = false,
    visiting: Bool,
    looking: Bool,
    found: Bool,
    lookedHere: Bool,
    hasTailscale: Bool,
    last: NearbyLook.Browse?
  ) {
    self.onLastPage = onLastPage
    self.inFront = inFront
    self.isCovered = isCovered
    self.visiting = visiting
    self.looking = looking
    self.found = found
    self.lookedHere = lookedHere
    self.hasTailscale = hasTailscale
    self.last = last
  }

  /// The wait before the next look; nil for none.
  package var wait: Duration? {
    guard onLastPage, inFront, !isCovered, !visiting, !looking else {
      return nil
    }
    guard lookedHere, last != .held else {
      return Self.first
    }
    return found || (last == .refused && !hasTailscale) ? nil : Self.again
  }
}
