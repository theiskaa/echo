import EchoLink
import EchoWire

extension HostService {
  /// This Mac's routes and its own user's other Macs, from one ask of Tailscale; nil when Tailscale gave none. An
  /// answer heard under a minute ago is used again, unless it was asked before `since`: the Macs a viewer is told of
  /// come only from an ask that started after it was let in, so the Macs of a Tailscale account this Mac has since
  /// left are never told. Sessions waiting together share one ask, and one that ends stops waiting without ending it.
  ///
  /// - Parameter since: The earliest an ask may have started for its answer to do; nil for any.
  /// - Returns: The answer, or nil.
  func tailnetAnswer(askedSince since: Duration? = nil) async -> TailnetAnswer? {
    if let tailnetHeard, elapsed() - tailnetHeard.at < Self.routesHold,
      since.map({ tailnetHeard.asked >= $0 }) ?? true
    {
      return tailnetHeard.answer
    }
    if let asking = askingTailnet, let since, asking.since < since {
      // The ask under way started too early: once it ends, one is asked for this.
      _ = await heardTailnet()
      return await tailnetAnswer(askedSince: since)
    }
    if askingTailnet == nil {
      askingTailnet = (elapsed(), [])
      // Unstructured: the ask is shared by every session waiting on it, so none cancels it; it runs to its end on its
      // own, as Tailscale is given two seconds.
      Task { [tailnet, weak self] in
        let heard = await tailnet?.answer()
        await self?.tailnetAsked(heard)
      }
    }
    return await heardTailnet()
  }

  /// The Macs on this Mac's tailnet that the session `number`'s viewer may be told of now, or nil: Tailscale's answer
  /// from an ask that started once the session was let in, then, with nothing waited on between the checks and the
  /// return, only while the session is still the one running and isn't ending, sharing is on, the viewer isn't
  /// stopped, and a viewer let in as a paired Mac still may connect. A viewer stopped, forgotten or replaced while
  /// Tailscale answers is told nothing.
  ///
  /// - Parameters:
  ///   - number: The session's connection.
  ///   - key: Its viewer's key.
  ///   - paired: Whether the viewer was let in as a paired Mac, rather than once.
  ///   - since: When the session was let in.
  /// - Returns: The Macs, or nil.
  func tailnetMacs(for number: Int, key: KeyHash, paired: Bool, since: Duration) async -> [TailnetMac]? {
    guard let answer = await tailnetAnswer(askedSince: since) else {
      return nil
    }
    if paired, await store.mac(with: key)?.mayConnectHere != true {
      return nil
    }
    guard current?.number == number, current?.key == key, ending[number] == nil, !sharingStops,
      stopped[key] == nil
    else {
      return nil
    }
    return answer.macs
  }

  func tailnetAsked(_ heard: TailnetAnswer?) {
    let asking = askingTailnet
    if let heard, let asking {
      tailnetHeard = (heard, asking.since, elapsed())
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
