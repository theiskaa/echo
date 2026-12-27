import EchoLink

/// Where a visit's tries stand across its sessions: when its link first dropped, the tries since, and whether the
/// ends since are Echo reopening on the other Mac or the Mac turning this one away. Each session's end is a step here,
/// which says what ``ReconnectRule`` is asked.
struct VisitTries {
  // The goodbyes taken as the copy quitting there: the first try waits two seconds, so a copy still there to say one is
  // slow to quit, and gone by the next.
  private static let quittingGoodbyes = 1
  // A session whose link answered this long, and that drew its picture or said why it has none, was a working one: its
  // end starts the two minutes afresh, where one that ended or handed over sooner counts toward the two minutes of the
  // drop before, so a link that keeps failing at once can't be tried at handshake speed for ever.
  private static let settled = Duration.seconds(2)
  // One that showed nothing, as each try that answers the clock a while and drops before its picture, counts as working
  // only once in this long, as a session with its picture hidden here is; so tries that never bring the picture back
  // end two minutes after the drop.
  private static let settledUnseen = Duration.seconds(30)

  private var droppedAt: Duration?
  private var tries = 0
  // Held from an end that follows Screen Recording off there until a connection lasts: a try that lands on the copy
  // still quitting there gets its goodbye, on a session that never knew the picture was off, and that is no Stop.
  private var reopening = false
  // Goodbyes from connections that got in since. More is a Mac turning this one away after a Stop there: it holds a
  // Stop for two and a half minutes from the click, past every try two minutes from the drop could make, so trying on
  // only meets more goodbyes.
  private var goodbyes = 0

  /// A session handed over to a standby. One that lasted starts the two minutes afresh; one handed over at once counts
  /// as a drop, so a path where every standby connects but goes silent again can't hand over for ever.
  ///
  /// - Parameters:
  ///   - lasted: How long its link answered once in.
  ///   - wasIn: What the visit showed as it handed over.
  ///   - at: When it handed over.
  ///   - lasting: How long a visit tries after a drop.
  /// - Returns: Whether the visit goes on with the standby: not once the drop is that long ago.
  mutating func handedOver(after lasted: Duration, showing wasIn: Watching?, at: Duration, lasting: Duration) -> Bool {
    if Self.settled(lasted, showing: wasIn) {
      self = VisitTries()
    } else if let since = droppedAt, at - since >= lasting {
      return false
    } else {
      droppedAt = droppedAt ?? at
    }
    return true
  }

  /// A session's link ended.
  ///
  /// - Parameters:
  ///   - error: Why it ended.
  ///   - inFor: How long the link answered once in, nil when the Mac never let this one in.
  ///   - givenUp: Whether the link was given up after a silence.
  ///   - wasIn: What the visit showed when the link ended, if the Mac had let this one in.
  ///   - at: When it ended.
  /// - Returns: The end as the rule is asked about it, this try counted from now.
  mutating func ended(
    _ error: LinkError,
    inFor: Duration?,
    givenUp: Bool,
    showing wasIn: Watching?,
    at: Duration
  ) -> ReconnectRule.End {
    let stayed = Self.settled(inFor ?? .zero, showing: wasIn)
    if stayed || wasIn != nil && droppedAt == nil {
      droppedAt = at
      tries = 0
    }
    // A connection that lasted is past the copy quitting there, whether or not it drew: its goodbye is a Stop.
    if (inFor ?? .zero) >= Self.settled {
      reopening = false
      goodbyes = 0
    }
    if ReconnectRule.reopens(wasIn) {
      reopening = true
    } else if inFor != nil, wasIn?.ended == true {
      goodbyes += 1
    }
    defer { tries += 1 }
    return ReconnectRule.End(
      error: error,
      wasIn: wasIn != nil,
      stopped: wasIn?.ended == true,
      reopening: reopening && goodbyes <= Self.quittingGoodbyes,
      since: droppedAt.map { at - $0 } ?? .zero,
      tries: tries,
      givenUp: givenUp,
      otherAccount: wasIn?.otherAccount == true
    )
  }

  // Whether a session that answered this long, showing this, was a working one.
  private static func settled(_ lasted: Duration, showing wasIn: Watching?) -> Bool {
    let shown = wasIn.map { $0.pictureShown || $0.locked || $0.pictureProblem != nil || $0.lidClosed } ?? false
    return lasted >= (shown ? settled : settledUnseen)
  }
}
