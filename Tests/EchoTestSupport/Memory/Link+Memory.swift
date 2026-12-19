import EchoLink
import EchoWire
import Foundation
import Synchronization

extension Link {
  /// Both ends of a link in memory, for testing a viewer and a shared Mac against each other in one process. The
  /// viewer's end opens file streams, which reach the shared Mac's.
  ///
  /// - Parameters:
  ///   - viewer: The viewer's key, which the shared Mac's end sees as its peer.
  ///   - host: The shared Mac's key, which the viewer's end sees as its peer.
  ///   - cleared: Called when the shared Mac's end is let in, or its request reaches the person.
  ///   - quiet: Called when the viewer's end stops its pings, as a link kept after its session does.
  ///   - reads: Called with the longest body each control receive accepts, on either end.
  ///   - fate: What becomes of each datagram, by its number on the side that sends it.
  ///   - submitting: Waited for by each datagram's send just before its permission is read and the bytes go.
  /// - Returns: The two ends, and a function that ends every lane and side stream, as a dropped connection would.
  public static func memoryPair(
    viewer: KeyHash,
    host: KeyHash,
    cleared: @escaping @Sendable () -> Void = {},
    quiet: @escaping @Sendable () -> Void = {},
    reads: @escaping @Sendable (Int) -> Void = { _ in },
    fate: @escaping @Sendable (Int) -> DatagramFate = { _ in .arrives },
    submitting: @escaping @Sendable () async -> Void = {}
  ) -> (viewer: Link, host: Link, close: @Sendable () -> Void) {
    let link = rawPair(
      viewer: viewer,
      host: host,
      cleared: cleared,
      quiet: quiet,
      reads: reads,
      fate: fate,
      submitting: submitting
    )
    return (link.viewer, link.host, link.close)
  }

  /// Both ends of a link in memory, as ``memoryPair(viewer:host:cleared:quiet:reads:)``, where each end's control
  /// lane, and the shared Mac's input lane, read only the kinds they are given, as a build of another time did, and a
  /// control message's bytes can be put toward either end as they are, as a later build might send a kind this one
  /// doesn't read.
  ///
  /// - Parameters:
  ///   - viewer: The viewer's key, which the shared Mac's end sees as its peer.
  ///   - host: The shared Mac's key, which the viewer's end sees as its peer.
  ///   - viewerReads: The control kinds the viewer's end reads; every kind when nil.
  ///   - hostReads: The control kinds the shared Mac's end reads; every kind when nil.
  ///   - hostInputReads: The input kinds the shared Mac's end reads; every kind when nil.
  ///   - cleared: Called when the shared Mac's end is let in, or its request reaches the person.
  ///   - quiet: Called when the viewer's end stops its pings, as a link kept after its session does.
  ///   - reads: Called with the longest body each control receive accepts, on either end.
  ///   - fate: What becomes of each datagram, by its number on the side that sends it.
  ///   - submitting: Waited for by each datagram's send just before its permission is read and the bytes go.
  /// - Returns: The two ends, a function that ends every lane and side stream, and two that put a framed control
  ///   message's bytes toward the viewer and the shared Mac.
  public static func rawPair(
    viewer: KeyHash,
    host: KeyHash,
    viewerReads: Set<UInt8>? = nil,
    hostReads: Set<UInt8>? = nil,
    hostInputReads: Set<UInt8>? = nil,
    cleared: @escaping @Sendable () -> Void = {},
    quiet: @escaping @Sendable () -> Void = {},
    reads: @escaping @Sendable (Int) -> Void = { _ in },
    fate: @escaping @Sendable (Int) -> DatagramFate = { _ in .arrives },
    submitting: @escaping @Sendable () async -> Void = {}
  ) -> (
    viewer: Link,
    host: Link,
    close: @Sendable () -> Void,
    toViewer: @Sendable (Data) throws(LinkError) -> Void,
    toHost: @Sendable (Data) throws(LinkError) -> Void
  ) {
    let control = LaneStream<ControlMessage>.rawPair(reads: reads, firstReads: viewerReads, secondReads: hostReads)
    let input = LaneStream<InputMessage>.rawPair(secondReads: hostInputReads)
    let video = LaneStream<Frame>.memoryPair()
    let datagrams = Datagrams.memoryPair(fate: fate, submitting: submitting)
    let ending = Ending()
    let arrivals = SideArrivals()
    // The side streams' breaks, or nil once the link closed: a stream opened after that never opens.
    let sides = Mutex<[@Sendable () -> Void]?>([])
    let close: @Sendable () -> Void = {
      control.close()
      input.close()
      video.close()
      datagrams.close()
      ending.finish()
      let breaks = sides.withLock { sides in
        defer { sides = nil }
        return sides ?? []
      }
      for close in breaks {
        close()
      }
    }
    let opening: @Sendable (KeptParts) async throws(LinkError) -> SideStream<FileMessage> = { _ throws(LinkError) in
      let (viewer, host) = try sides.withLock { (sides) throws(LinkError) in
        guard sides != nil else {
          throw .closed
        }
        let (viewer, host, breaks) = SideStream<FileMessage>.memoryPair()
        sides?.append(breaks)
        return (viewer, host)
      }
      if !arrivals.offer(host) {
        await host.end()
      }
      return viewer
    }
    return (
      Link(
        local: viewer,
        peer: host,
        control: control.first,
        input: input.first,
        video: video.0,
        datagrams: datagrams.first,
        ending: ending,
        opening: opening,
        kept: EndedConnections.kept,
        quiet: quiet,
        ends: close
      ),
      Link(
        local: host,
        peer: viewer,
        control: control.second,
        input: input.second,
        video: video.1,
        datagrams: datagrams.second,
        ending: ending,
        arrivals: arrivals,
        kept: EndedConnections.kept,
        cleared: cleared,
        ends: close
      ),
      close,
      control.toFirst,
      control.toSecond
    )
  }
}
