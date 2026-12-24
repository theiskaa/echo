/// What is kept of connections and streams, never let go while Echo runs, below macOS 27 (``forGood``). On macOS 26.2
/// a QUIC stream's last copy going cancels it, also once it was cancelled before, and the cancel reads the stream's own
/// metadata, which stops the process once the stream itself is no longer connected, whatever its connection's state:
/// when the other side ended its connection (it said goodbye, quit, crashed, dropped off the network or only probed:
/// seen on 2026-12-03 on a viewer letting go of its link after the shared Mac quit, and on a shared Mac letting go of a
/// probe's streams), when it reset one stream of a live connection (a viewer leaving mid-drop, 2026-12-05), and when
/// this side cancelled the stream's last receive a moment before (a viewer that gave up a silent link, handed over to a
/// standby and disconnected, three times on 2026-12-23). None of these can be told in time, so neither Mac ever lets go
/// of a stream: each keeps every one from the moment it opens or arrives, lanes and side streams alike, and reads it so
/// that no cancellation reaches Network (`ShieldedReceive`). The shared Mac keeps every connection it takes too, as
/// `LinkListener` says, and a viewer ends the one it dialled by cancelling it (`DialledConnection`).
///
/// What the shared Mac keeps of the connections other Macs make is weighed, by what each part costs about, and past
/// ``most`` it stops taking new ones and says so: a crowd of connections then ends in a stop the person sees, which
/// opening Echo again clears, not in the Mac running out of memory. What a viewer keeps of its own links is not
/// weighed, but for ``draining`` while a read it gave up on ends, as only its person makes it: some 65 KB a visit and
/// 31 KB a look (macOS 26.2, 976 visits and 1,884 looks over loopback).
package enum EndedConnections {
  // Measured on loopback (27, with keeping forced on, both sides in one process, after the dialing side let go and
  // Network's own caches lapsed): a kept connection with nothing on it costs 15 KB; a stream read to its end costs
  // 85 KB once it carried a few MB, 10 KB when it carried a byte, and 6 KB when the read was cut at its second, as
  // that ends receiving on it. A look, while it opened three lanes, left 73 KB for a connection and lanes that carried
  // little.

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
  /// weighed at 286 KB, and so does each look by an Echo up to 0.3.0: two such Macs' panels asking a hundred times a
  /// day weigh 57 MB a day, and this lasts a week of that between launches, while a flood stops it after at most some
  /// 32,000 connections. A look since leaves a connection alone, 16 KB.
  package static let most = 512_000_000

  /// Whether what the shared Mac takes, and every stream a viewer opens, is kept for good: below macOS 27 it is, for
  /// the traps above and for a connection's last copy going inside Network's own cleanup, under the lock that cleanup
  /// holds (`LinkListener`), all seen on 26.2, with no later 26 shown to have fixed them. macOS 27 runs that release
  /// after the lock is dropped, and letting go of every connection there, those that never reached ready too, and of
  /// every stream, lanes, side streams and unread ones alike, never trapped where it had opened (`Openings`) and no
  /// cancelled task had begun to read it (`ShieldedReceive`): thousands of dials on loopback, 27.0.1. So there nothing
  /// is kept, and nothing weighs. An iPad or iPhone keeps on every version.
  ///
  /// - Parameter major: The major version of macOS this Mac runs; nil on an iPad or iPhone.
  /// - Returns: Whether it is kept for good.
  package static func keptForGood(macOS major: Int?) -> Bool {
    guard let major else {
      return true
    }
    return major < 27
  }
}
