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
    /// The viewer asks for at most this many new pictures a second, from now on, through the session that heard it,
    /// by the number ``Picture/attach()`` gave it: one heard by a session the picture was kept from, dealt with only
    /// after, is dropped, so a kept picture's next session starts at 60.
    case cap(FrameCap, from: UInt64)
    /// The pointer is drawn in the picture from now, or not, as the session that heard it says; one heard by a session
    /// the picture was kept from is dropped, as its cap is.
    case pointer(Bool, from: UInt64)
    /// The session passed a frame on to the link: the next may be made.
    case passedOn
  }

  /// Deals with something the session heard, in the order it was heard.
  ///
  /// - Parameter event: What was heard.
  func handle(_ event: Event) {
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
    case .cap(let cap, let session):
      if attached == session {
        line.schedule.cap(cap)
      }
    case .pointer(let shows, let session):
      if attached == session {
        show(pointer: shows)
      }
    case .passedOn:
      break
    }
    proceed()
  }
}
