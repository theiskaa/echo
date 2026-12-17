import EchoLink
import EchoWire

extension HostService {
  /// This Mac's routes and its own user's other Macs, from one ask of Tailscale; nil when Tailscale gave none, or the
  /// task asking was cancelled. An answer heard under a minute ago is used again, unless it was asked before the
  /// moment given: what a viewer is told comes only from an ask that started after it was let in, or after it asked,
  /// so nothing of a Tailscale account this Mac has since left is told. Sessions waiting together share one ask, and
  /// one that ends stops waiting without ending it, and asks nothing more.
  ///
  /// - Parameter before: How many asks had started at the moment the answer must be asked after; nil for any.
  /// - Returns: The answer, or nil.
  func tailnetAnswer(after before: Int? = nil) async -> TailnetAnswer? {
    guard !Task.isCancelled else {
      return nil
    }
    if let tailnetHeard, elapsed() - tailnetHeard.at < Self.routesHold,
      before.map({ tailnetHeard.ask > $0 }) ?? true
    {
      return tailnetHeard.answer
    }
    if let asking = askingTailnet, let before, asking.ask <= before {
      // The ask under way started too early: once it ends, one is asked for this, unless the task asking was
      // cancelled meanwhile.
      _ = await heardTailnet()
      return await tailnetAnswer(after: before)
    }
    if askingTailnet == nil {
      tailnetAsks += 1
      askingTailnet = (tailnetAsks, [])
      // Unstructured: the ask is shared by every session waiting on it, so none cancels it; it runs to its end on its
      // own, as Tailscale is given two seconds.
      Task { [tailnet, weak self] in
        let heard = await tailnet?.answer()
        await self?.tailnetAsked(heard)
      }
    }
    return await heardTailnet()
  }

  /// This Mac's routes that the session `number`'s viewer may be told of now, or nil: from an ask that started once
  /// the session was let in, and only while the viewer may still be told them (``mayReceiveRoutes(_:key:paired:)``).
  ///
  /// - Parameters:
  ///   - number: The session's connection.
  ///   - key: Its viewer's key.
  ///   - paired: Whether the viewer was let in as a paired Mac, rather than once.
  ///   - asksBefore: How many asks of Tailscale had started as the session was let in.
  /// - Returns: The routes, or nil.
  func tailnetRoutes(for number: Int, key: KeyHash, paired: Bool, asksBefore: Int) async -> [TailnetRoute]? {
    guard let answer = await tailnetAnswer(after: asksBefore),
      await mayReceiveRoutes(number, key: key, paired: paired)
    else {
      return nil
    }
    return answer.routes
  }

  /// The Macs on this Mac's tailnet that the session `number`'s viewer may be told of now, as it asks, or nil: from an
  /// ask that started once it asked, and only while the viewer may still be told them
  /// (``mayReceiveRoutes(_:key:paired:)``). A viewer stopped, forgotten or replaced while Tailscale answers is told
  /// nothing.
  ///
  /// - Parameters:
  ///   - number: The session's connection.
  ///   - key: Its viewer's key.
  ///   - paired: Whether the viewer was let in as a paired Mac, rather than once.
  /// - Returns: The Macs, or nil.
  func tailnetMacs(for number: Int, key: KeyHash, paired: Bool) async -> [TailnetMac]? {
    guard let answer = await tailnetAnswer(after: tailnetAsks),
      await mayReceiveRoutes(number, key: key, paired: paired)
    else {
      return nil
    }
    return answer.macs
  }

  // Whether the session `number`'s viewer may still be told of the tailnet: a viewer let in as a paired Mac still may
  // connect, then, with nothing waited on between these checks and the return, the session is still the one running
  // and isn't ending, sharing is on, and the viewer isn't stopped.
  private func mayReceiveRoutes(_ number: Int, key: KeyHash, paired: Bool) async -> Bool {
    if paired, await store.mac(with: key)?.mayConnectHere != true {
      return false
    }
    return current?.number == number && current?.key == key && ending[number] == nil && !sharingStops
      && stopped[key] == nil
  }

  func tailnetAsked(_ heard: TailnetAnswer?) {
    let asking = askingTailnet
    if let heard, let asking {
      tailnetHeard = (heard, asking.ask, elapsed())
    }
    for waiting in asking?.waiting ?? [] {
      waiting.yield(heard)
      waiting.finish()
    }
    askingTailnet = nil
  }

  // Waits for the ask under way to end.
  private func heardTailnet() async -> TailnetAnswer? {
    let (answers, answer) = AsyncStream<TailnetAnswer?>.makeStream()
    askingTailnet?.waiting.append(answer)
    for await heard in answers {
      return heard
    }
    return nil
  }
}
