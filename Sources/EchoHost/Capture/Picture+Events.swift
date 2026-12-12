import EchoWire

extension Picture {
  /// What the session tells the picture of the link and the viewer.
  enum Event: Sendable {
    /// The viewer received a frame; the time is when its acknowledgement arrived here.
    case acknowledged(FrameAck, at: UInt64)
    /// One of this Mac's clock probes came back, which times the path to the viewer: its round trip, less the time the
    /// viewer held it, its way there from this Mac's clock to the viewer's, and when it came back, in host time.
    case probed(UInt64, oneWay: UInt64, at: UInt64)
    /// A frame never left.
    case dropped(UInt32)
    /// The link took a frame only after a wait, at this host time: its own queue is full, so the rate comes down at
    /// once.
    case blocked(at: UInt64)
    /// Side bytes left on the link beside the frames, at this host time, which count in what the link delivers.
    case sideSent(Int, at: UInt64)
    /// The next frame of this generation decodes alone; a request about an older one is ignored.
    case keyFrame(UInt32)
    /// The viewer asks for at most this many new pictures a second, from now on; a kept picture's next session starts
    /// at 60.
    case cap(FrameCap)
  }

  /// Hands the picture something the session heard, without waiting, so the lane's reader that heard it never waits
  /// on the capture queue. Events are dealt with in the order they were handed over.
  ///
  /// - Parameter event: What was heard.
  nonisolated func hear(_ event: Event) {
    send.yield(event)
  }

  /// Starts dealing with what the session hears, once.
  func listen() {
    guard listening == nil else {
      return
    }
    let events = events
    // Unstructured: acknowledgements arrive on the input lane's reader, which never waits on the capture queue; this
    // task hands them over in order, until `finish()` ends the stream.
    listening = Task { [weak self] in
      for await event in events {
        await self?.handle(event)
      }
    }
  }

  private func handle(_ event: Event) {
    switch event {
    case .acknowledged(let ack, let at):
      // Each stall is logged as it ends, with how long the viewer acknowledged nothing: read beside the viewer's log of
      // the same moment, it says whether the link or the viewer went quiet.
      if let since = line.schedule.acknowledged(ack.id, received: ack.received, at: at), at >= since {
        let length = (at - since) / 1_000_000
        Log.picture.notice("Stalled for \(length, privacy: .public) ms after a second with nothing acknowledged")
      }
    case .probed(let roundTrip, let oneWay, let at):
      line.schedule.probed(roundTrip, oneWay: oneWay, at: at)
    case .dropped(let id):
      line.schedule.dropped(id)
    case .blocked(let at):
      line.schedule.blocked(at: at)
    case .sideSent(let bytes, let at):
      line.schedule.sideSent(bytes, at: at)
    case .keyFrame(let generation):
      guard generation == line.generation else {
        return
      }
      line.schedule.requestKeyFrame()
    case .cap(let cap):
      line.schedule.cap(cap)
    }
    proceed()
  }
}
