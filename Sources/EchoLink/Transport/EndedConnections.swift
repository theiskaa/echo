import Foundation

/// What is kept of connections and streams, never let go while Echo runs, below macOS 27 (``forGood``). On macOS 26.2
/// a QUIC stream's last copy going cancels it, and the cancel reads the stream's own metadata, which traps once the
/// stream itself is no longer connected, whatever its connection's state: when the other side ended its connection (it
/// said goodbye, quit, crashed, dropped off the network or only probed: seen on 2026-12-03 on a viewer letting go of
/// its link after the shared Mac quit, and on a shared Mac letting go of a probe's streams), and when it reset one
/// stream of a live connection (a viewer leaving mid-drop, 2026-12-05). A viewer keeps a link the other Mac ended and
/// lets go of one it ended itself, which has never trapped; a shared Mac can't tell any of this apart, so it keeps
/// every stream it is given, lanes and side streams alike, and every connection it takes, as `LinkListener` says.
///
/// So what the shared Mac keeps of the connections other Macs make is weighed, by what each part costs about, and past
/// ``most`` it stops taking new ones and says so: a crowd of connections then ends in a stop the person sees, which
/// opening Echo again clears, not in the Mac running out of memory. What a viewer keeps of its own links is not
/// weighed, as only its person makes it.
package enum EndedConnections {
  // Measured on loopback (27, with keeping forced on, both sides in one process, after the dialing side let go and
  // Network's own caches lapsed): a kept connection with nothing on it costs 15 KB; a stream read to its end costs
  // 85 KB once it carried a few MB, 10 KB when it carried a byte, and 6 KB when the read was cut at its second, as
  // that ends receiving on it. A panel's probe left 73 KB for a connection and three lanes that carried little.

  /// What a kept connection costs: 15 KB measured.
  package static let connection = 16_000
  /// What a kept session lane costs: a lane is read to its end, and one that carried a session's picture costs what
  /// any stream read to its end after a few MB does, 85 KB measured.
  package static let lane = 90_000
  /// What a kept stream no session read to its end costs, read to its end: 85 KB at most. One still sending after its
  /// second weighs ``draining`` more while it is read on.
  package static let unread = 90_000
  /// What a stream weighs while it is read to its end after whoever read it gave up, for as long as that lasts: as much
  /// as a stream never read holds, a full receive window, 1.31 MB measured, as a read in flight holds what came for it.
  package static let draining = 1_400_000
  /// How much the shared Mac keeps before it stops taking connections. A visit keeps a connection and three lanes,
  /// weighed at 286 KB, so two Macs' panels asking a hundred times a day weigh 57 MB a day: this lasts a week of that
  /// between launches, while a flood stops it after at most some 32,000 connections.
  package static let most = 512_000_000

  /// Whether what the shared Mac takes, and what a viewer keeps of a link the other Mac ended, is kept for good: below
  /// macOS 27 it is, for the traps above and for a connection's last copy going inside Network's own cleanup, under
  /// the lock that cleanup holds (`LinkListener`), all seen on 26.2, with no later 26 shown to have fixed them. macOS
  /// 27 runs that release after the lock is dropped, and letting go of every connection and stream there, those that
  /// never reached ready, those dropped as their sessions ended, side streams and unread ones alike, never trapped
  /// (thousands of dials on loopback, 27.0.1), so there nothing is kept, and nothing weighs. An iPad or iPhone keeps
  /// as it always has.
  package static let forGood: Bool = {
    #if os(macOS)
      ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 27
    #else
      true
    #endif
  }()

  /// What this Mac keeps, under its rule.
  package static let kept = KeptParts(most: most, forGood: forGood)
}
