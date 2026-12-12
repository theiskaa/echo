import Synchronization

/// What is kept of connections and streams, never let go while Echo runs. On macOS 26.2 a QUIC stream's last copy
/// going cancels it, and the cancel reads the stream's own metadata, which traps once the stream itself is no longer
/// connected, whatever its connection's state: when the other side ended its connection (it said goodbye, quit,
/// crashed, dropped off the network or only probed: seen on 2026-12-03 on a viewer letting go of its link after the
/// shared Mac quit, and on a shared Mac letting go of a probe's streams), and when it reset one stream of a live
/// connection (a viewer leaving mid-drop, 2026-12-05). A viewer keeps a link the other Mac ended and lets go of one it
/// ended itself, which has never trapped; a shared Mac can't tell any of this apart, so it keeps every stream it is
/// given, lanes and side streams alike, and every connection it takes, as `LinkListener` says.
///
/// So what the shared Mac keeps of the connections other Macs make is weighed, by what each part costs about, and past
/// ``most`` it stops sharing and says so: a crowd of connections then ends in a stop the person sees, which opening
/// Echo again clears, not in the Mac running out of memory. What a viewer keeps of its own links is not weighed, as
/// only its person makes it.
package enum EndedConnections {
  /// What a kept connection costs: 5 to 10 KB, taken over and dropped at once, with its streams asked for (200 dials on
  /// loopback, macOS 27).
  package static let connection = 10_000
  /// What a kept stream costs: about 15 KB (10,000 kept on loopback, macOS 27).
  package static let stream = 15_000
  /// How much the shared Mac keeps before it stops sharing. A visit or a panel's probe keeps a connection and three
  /// lanes, about 55 KB, so two Macs' panels asking a hundred times a day keep 11 MB a day: this lasts six weeks of
  /// that between launches, while it takes a flood of some 50,000 connections, half a gigabyte, to stop it.
  package static let most = 512_000_000

  private static let kept = Mutex<(parts: [any Sendable], bytes: Int)>(([], 0))

  /// Keeps what holds an ended connection's streams for as long as Echo runs.
  ///
  /// - Parameter parts: A link, or what holds its streams.
  package static func keep(_ parts: any Sendable) {
    keep(parts, weighing: 0)
  }

  /// Keeps a connection or stream another Mac made the shared Mac take, for as long as Echo runs, and weighs it.
  ///
  /// - Parameters:
  ///   - parts: The connection or stream.
  ///   - bytes: What it costs, about: ``connection`` or ``stream``.
  package static func keep(_ parts: any Sendable, weighing bytes: Int) {
    kept.withLock { kept in
      kept.parts.append(parts)
      kept.bytes += bytes
    }
  }

  /// How many are kept.
  package static var count: Int {
    kept.withLock { $0.parts.count }
  }

  /// What the shared Mac keeps, weighed.
  package static var bytes: Int {
    kept.withLock { $0.bytes }
  }

  /// Whether what the shared Mac keeps is past ``most``.
  package static var isFull: Bool {
    isPast(bytes)
  }

  /// Whether so much kept is past ``most``.
  ///
  /// - Parameter bytes: What is kept, weighed.
  /// - Returns: Whether it is.
  static func isPast(_ bytes: Int) -> Bool {
    bytes > most
  }
}
