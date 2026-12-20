import EchoLink
import EchoWire

/// Whether files the other Mac offers come here by themselves, wait for the person to ask, or are left. Only after this
/// Mac let go, in a visit where the person took control, and one offer a let go, so the other Mac can't push offers at
/// will; but for a device that hears of copies as they are made, which takes each offer made while it holds the other
/// Mac, for Bring. What comes by itself is bounded, as nobody chose it: the person may have copied the files to paste
/// them there; and it is only what the device it comes to takes by itself (``BringAlone``). After a let go the person
/// asked for, as to bring what the other Mac copied, it all comes without Bring, as they chose it. On a device that
/// hears of copies as they are made (``BringAlone/asMade``), an offer that comes while it holds the other Mac is a
/// copy made as it held it, maybe only to paste there: none of it comes by itself, and all of it waits for Bring.
public enum BringRule {
  /// What becomes of an offer.
  public enum Choice: Equatable, Sendable {
    /// Fetched now.
    case bring
    /// Shown with Bring, until it is pressed.
    case ask
    /// A picture larger than one is held: said, never fetched.
    case tooBig
    /// Nothing shown, nothing fetched.
    case leave
  }

  /// The most that comes by itself, in the files' own bytes: over the internet, at the 1.0–1.3 MB/s measured, about
  /// half a minute of link, and it can't fill a disk.
  public static let most: UInt64 = 32 << 20
  /// How long after a let go an offer is taken: the walk of the most a transfer carries, 100,000 items, took 4.5 s on
  /// an M5 Pro, and may take twice that on a Mac half as fast.
  public static let within = Duration.seconds(15)

  /// What becomes of an offer.
  ///
  /// - Parameters:
  ///   - offered: The offer.
  ///   - alone: What this device takes by itself.
  ///   - asked: Whether the person asked for what the other Mac copied as this Mac let go: then it all comes without
  ///     the Bring step, whatever its size, but for a picture larger than one is held.
  ///   - writes: Whether this Mac's clipboard may take what comes: the person took control in this visit.
  ///   - holding: Whether this device holds the other Mac now, on a device that hears of copies as they are made: then
  ///     no let go is waited for, nothing counts as asked, and it waits for Bring.
  ///   - sinceLetGo: How long ago this Mac last let go; nil if it never did.
  ///   - taken: Whether an offer was already taken since that let go.
  /// - Returns: What becomes of it.
  public static func choice(
    for offered: FilesOffered,
    alone: BringAlone,
    asked: Bool,
    writes: Bool,
    holding: Bool = false,
    sinceLetGo: Duration?,
    taken: Bool
  ) -> Choice {
    let asMade = holding && alone.asMade
    let answers = sinceLetGo.map { $0 <= within && !taken } ?? false
    guard writes, asMade || answers else {
      return .leave
    }
    if offered.purpose == .pastedPicture, offered.bytes > HeldPicture.longest {
      return .tooBig
    }
    if asMade {
      return .ask
    }
    if asked {
      return .bring
    }
    return alone.takes(offered) && offered.bytes <= most ? .bring : .ask
  }
}
