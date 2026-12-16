#if DEBUG
  import EchoWire

  /// Times each new picture the shared Mac starts, for a debug build's log: from this device telling it the viewport, to
  /// its start, to the new generation's first frame arriving, to that frame reaching the screen. The first frame can come
  /// before the start does, on its own lane; a start that no viewport asked for, as after a key frame or a display's
  /// change, has no ask. Only the newest generation is timed: one replaced before it showed says nothing.
  struct CropWatch {
    // The newest picture started, and what is known of its way to the screen so far.
    private struct Start {
      let generation: UInt32
      var asked: UInt64?
      var started: UInt64?
      var size = "-"
      var part = false
      var arrived: (at: UInt64, bytes: Int, qp: UInt8, key: Bool)?
    }

    private var asked: UInt64?
    private var start: Start?
    // The last generation timed to the screen: its later frames time nothing.
    private var shownGeneration: UInt32?

    /// A viewport was told to the shared Mac.
    ///
    /// - Parameter now: Host time.
    mutating func asked(at now: UInt64) {
      asked = now
    }

    /// The shared Mac started a picture.
    ///
    /// - Parameters:
    ///   - started: What it started.
    ///   - now: Host time.
    mutating func started(_ started: StreamStarted, at now: UInt64) {
      guard shownGeneration.map({ started.generation > $0 }) ?? true else {
        return
      }
      if start?.generation != started.generation {
        start = Start(generation: started.generation)
      }
      start?.started = now
      start?.size = "\(started.width)x\(started.height)"
      start?.part = started.region != nil
      start?.asked = asked
      asked = nil
    }

    /// A frame arrived; the first of a newer generation begins its timing, if its start hasn't yet.
    ///
    /// - Parameter record: The frame.
    mutating func arrived(_ record: FrameRecord) {
      guard shownGeneration.map({ record.generation > $0 }) ?? true else {
        return
      }
      if start.map({ record.generation > $0.generation }) ?? true {
        start = Start(generation: record.generation)
      }
      guard start?.generation == record.generation, start?.arrived == nil else {
        return
      }
      start?.arrived = (record.received, record.bytes, record.qp, record.isKey)
    }

    /// A frame reached the screen.
    ///
    /// - Parameters:
    ///   - record: The frame.
    ///   - presented: When.
    /// - Returns: The start's fields, once its first frame shows.
    mutating func shown(_ record: FrameRecord, at presented: UInt64) -> String? {
      guard let start, start.generation == record.generation, let arrived = start.arrived else {
        return nil
      }
      self.start = nil
      shownGeneration = start.generation
      let ask = start.asked.flatMap { asked in start.started.map { Self.milliseconds(asked, $0) } } ?? "-"
      let toArrival = start.started.map { Self.signed($0, arrived.at) } ?? "-"
      let total = start.asked.map { Self.milliseconds($0, presented) } ?? "-"
      return
        "gen=\(start.generation) size=\(start.size) part=\(start.part ? 1 : 0) ask=\(ask) arrive=\(toArrival) "
        + "shown=\(Self.milliseconds(arrived.at, presented)) total=\(total) kb=\(arrived.bytes / 1_000) "
        + "qp=\(arrived.qp) key=\(arrived.key ? 1 : 0)"
    }

    private static func milliseconds(_ from: UInt64, _ to: UInt64) -> String {
      String((to > from ? to - from : 0) / 1_000_000)
    }

    // Negative when the first frame came before the start did.
    private static func signed(_ from: UInt64, _ to: UInt64) -> String {
      String(Int64(bitPattern: to &- from) / 1_000_000)
    }
  }
#endif
