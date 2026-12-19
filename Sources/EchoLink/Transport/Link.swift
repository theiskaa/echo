import EchoWire

/// One connection between the two Macs: who is on the other end, its three lanes, its datagrams, and the side streams
/// of the file lane, which the viewer opens, one per transfer. The connection lasts as long as its lanes are kept.
public struct Link: Sendable {
  /// This Mac's key.
  public let local: KeyHash
  /// The other Mac's key, as its TLS handshake proved it.
  public let peer: KeyHash
  /// Hello, pairing, displays, the viewport, the stream started, key frame requests, notices, clock probes and the
  /// shared Mac's copied text.
  public let control: LaneStream<ControlMessage>
  /// Keys, pointer, clicks, scroll, let go, the viewer's copied text and frame acknowledgements.
  public let input: LaneStream<InputMessage>
  /// Frames.
  public let video: LaneStream<Frame>
  /// The connection's datagrams, which carry sound.
  public let datagrams: Datagrams
  /// What the link carries, counted as it goes.
  public let tally: LinkTally
  /// The kind of the first interface of its path as it connected; nil where the path showed none, or there is no path.
  public let interface: LinkInterface?
  /// The address this side dialled that connected, as a viewer that raced several notes it; nil where it didn't say.
  public var dialledAt: String?
  let ending: Ending
  // Opens a side stream, told what keeps it: this link's own keeping, never captured, so what it keeps of this link
  // never keeps the keeping too.
  private let opening: @Sendable (KeptParts) async throws(LinkError) -> SideStream<FileMessage>
  private let arrivals: SideArrivals
  // What keeps this link, and the side streams it opens, once the other Mac ended them, by its rule.
  private let kept: KeptParts
  /// Says the link no longer waits at the door: it was let in, or its request reached the person.
  let cleared: @Sendable () -> Void
  // Stops the connection's own keep-alive pings, so a connection kept after its session lets itself time out.
  private let quiet: @Sendable () -> Void
  // Ends the connection at once as this Mac lets it go having ended it, where its last copy going doesn't.
  private let ends: @Sendable () -> Void
  private let readHealth: @Sendable () async -> LinkHealth?

  /// Makes a link of lanes already open: QUIC's, or, in this package's tests, memory's.
  ///
  /// - Parameters:
  ///   - local: This Mac's key.
  ///   - peer: The other Mac's key.
  ///   - control: The control lane.
  ///   - input: The input lane.
  ///   - video: The video lane.
  ///   - datagrams: The connection's datagrams; none where the link carries none.
  ///   - ending: Fires when the connection ends.
  ///   - opening: Opens a side stream of the file lane, on the viewer's side, told what keeps it: `kept`. Nothing opens
  ///     one on the shared Mac's.
  ///   - arrivals: The side streams the other Mac opens, on the shared Mac's side.
  ///   - kept: What keeps the link, and the side streams it opens, once the other Mac ended them: named by every maker
  ///     of a link, so none keeps by another rule than the one it was given.
  ///   - cleared: Called once the link is let in, or its request reaches the person: it no longer counts as
  ///     waiting at the door. Nothing for a link the viewer dialled.
  ///   - quiet: Stops the connection's keep-alive pings. Nothing where there are none.
  ///   - ends: Ends the connection as this Mac lets it go having ended it, whatever still reads it or not. Nothing
  ///     where the connection ends as its last copy goes, as QUIC's does.
  ///   - health: Reads what QUIC believes of the path. Nil where there is no QUIC.
  ///   - tally: Counts what the link carries. Nothing is counted where there is no QUIC.
  ///   - interface: The kind of the first interface of its path as it connected. None where there is no QUIC.
  package init(
    local: KeyHash,
    peer: KeyHash,
    control: LaneStream<ControlMessage>,
    input: LaneStream<InputMessage>,
    video: LaneStream<Frame>,
    datagrams: Datagrams = .none,
    ending: Ending,
    opening: @escaping @Sendable (KeptParts) async throws(LinkError) -> SideStream<FileMessage> = { _ in
      throw .closed
    },
    arrivals: SideArrivals = SideArrivals(),
    kept: KeptParts,
    cleared: @escaping @Sendable () -> Void = {},
    quiet: @escaping @Sendable () -> Void = {},
    ends: @escaping @Sendable () -> Void = {},
    health: @escaping @Sendable () async -> LinkHealth? = { nil },
    tally: LinkTally = LinkTally(),
    interface: LinkInterface? = nil
  ) {
    self.local = local
    self.peer = peer
    self.control = control
    self.input = input
    self.video = video
    self.datagrams = datagrams
    self.ending = ending
    self.opening = opening
    self.arrivals = arrivals
    self.kept = kept
    self.cleared = cleared
    self.quiet = quiet
    self.ends = ends
    readHealth = health
    self.tally = tally
    self.interface = interface
  }

  /// What QUIC believes of the path now, for the log: nil where Network has nothing to report, or once the connection
  /// has ended.
  public func health() async -> LinkHealth? {
    guard !ending.hasEnded else {
      return nil
    }
    return await readHealth()
  }

  /// Opens a stream of the file lane for one transfer: the viewer's side only. A Mac that doesn't let it open within
  /// two seconds fails it, and the session goes on.
  ///
  /// - Returns: The stream; whoever holds it calls ``SideStream/end()`` once the transfer is over.
  /// - Throws: ``LinkError/notOpened`` when it didn't open in time, ``LinkError/closed`` when the connection ended, and
  ///   on the shared Mac, which opens none.
  public func openFileStream() async throws(LinkError) -> SideStream<FileMessage> {
    try await opening(kept)
  }

  /// The file lane's streams the other Mac opens from now on, for the session to take: the shared Mac's side only.
  /// One opened before this is called, or after the session stops reading, is ended at once; whoever takes one
  /// calls ``SideStream/end()`` once its transfer is over. Only the first call gets them.
  ///
  /// - Returns: The streams, as they arrive.
  public func fileStreams() -> AsyncStream<SideStream<FileMessage>> {
    arrivals.take()
  }

  /// Whether the connection has ended, asked without waiting.
  public var hasEnded: Bool {
    ending.hasEnded
  }

  /// Whether the connection has ended, or ends within `limit`: what a transfer whose stream failed asks, to tell a link
  /// that went from a stream the other Mac ended, as the connection's state follows its streams' failure only by a
  /// moment.
  ///
  /// - Parameters:
  ///   - limit: How long the connection is given to show it ended.
  ///   - pause: The clock's sleep.
  /// - Returns: Whether it ended.
  public func ends(within limit: Duration, pause: @escaping @Sendable (Duration) async throws -> Void) async -> Bool {
    guard !ending.hasEnded else {
      return true
    }
    return await withTaskGroup(of: Bool.self) { group in
      group.addTask {
        await ending.wait()
        return true
      }
      group.addTask {
        try? await pause(limit)
        return false
      }
      let ended = await group.next() ?? false
      group.cancelAll()
      return ended
    }
  }

  /// Returns once the connection has ended, without reading from any lane, or when this task is cancelled.
  ///
  /// A pending receive must never be cancelled on a lane that is still in use: on QUIC that ends the stream. This
  /// is how to notice the other Mac leaving while not reading.
  public func untilClosed() async {
    await ending.wait()
  }

  /// A link this Mac is done with, such as a standby it doesn't need, whichever Mac ended it: let go as ended here,
  /// unless the other Mac has ended it, when it is kept.
  package func discard() {
    letGo(endedHere: !hasEnded)
  }

  /// The session is over and this copy of the link is about to go. One this Mac ended itself goes as usual, and its
  /// going ends the connection, though nothing reads it any more; one the other Mac ended (it said goodbye, quit,
  /// crashed or dropped off the network) is kept and never let go where what keeps it keeps for good
  /// (``EndedConnections``), with its pings stopped so the connection times out by itself.
  ///
  /// - Parameter endedHere: Whether this Mac ended the session, as the person disconnecting or quitting does.
  /// - Returns: Whether it was kept.
  @discardableResult
  package func letGo(endedHere: Bool) -> Bool {
    letGo(endedHere: endedHere, to: kept)
  }

  /// The same, keeping by `kept`'s rule.
  ///
  /// - Parameters:
  ///   - endedHere: Whether this Mac ended the session.
  ///   - kept: What keeps a link the other Mac ended.
  /// - Returns: Whether it was kept.
  func letGo(endedHere: Bool, to kept: KeptParts) -> Bool {
    guard !endedHere else {
      ends()
      return false
    }
    quiet()
    return kept.keep(parts)
  }

  // What keeping this link keeps: its lanes, its datagrams and what holds its connection, but not what keeps it, nor
  // the side streams that arrive, which hold what keeps them and are kept as each arrives: a keeping that kept those
  // would keep itself, and never go.
  private var parts: any Sendable {
    (control, input, video, datagrams, ending, opening, cleared, quiet, readHealth, tally)
  }
}

#if DEBUG
  extension Link {
    /// The same connection, its lanes carrying nothing while `fault` holds it: a stall made on purpose.
    ///
    /// - Parameter fault: The fault, which numbers this link among those it may hold.
    /// - Returns: The link.
    package func held(by fault: LinkFault) -> Link {
      let number = fault.number()
      return copy(
        control: control.held(by: fault, as: number),
        input: input.held(by: fault, as: number),
        video: video.held(by: fault, as: number),
        datagrams: datagrams.held(by: fault, as: number),
        interface: interface
      )
    }

    /// The same connection, each open of its datagram channel going on only once `wait` returns.
    ///
    /// - Parameter wait: Waited for before each open.
    /// - Returns: The link.
    package func openingDatagrams(after wait: @escaping @Sendable () async -> Void) -> Link {
      copy(
        control: control,
        input: input,
        video: video,
        datagrams: datagrams.opening(after: wait),
        interface: interface
      )
    }

    /// The same connection, as if its path went over `interface`: what a bench on loopback names to stand for a link
    /// of that kind.
    ///
    /// - Parameter interface: The interface it reports.
    /// - Returns: The link.
    package func reporting(_ interface: LinkInterface?) -> Link {
      copy(control: control, input: input, video: video, datagrams: datagrams, interface: interface)
    }

    // The same connection with these lanes, datagrams and interface, every other part its own. Where it was dialled
    // isn't carried over, as it is set apart from the parts a link is made of.
    private func copy(
      control: LaneStream<ControlMessage>,
      input: LaneStream<InputMessage>,
      video: LaneStream<Frame>,
      datagrams: Datagrams,
      interface: LinkInterface?
    ) -> Link {
      Link(
        local: local,
        peer: peer,
        control: control,
        input: input,
        video: video,
        datagrams: datagrams,
        ending: ending,
        opening: opening,
        arrivals: arrivals,
        kept: kept,
        cleared: cleared,
        quiet: quiet,
        ends: ends,
        health: readHealth,
        tally: tally,
        interface: interface
      )
    }
  }
#endif
