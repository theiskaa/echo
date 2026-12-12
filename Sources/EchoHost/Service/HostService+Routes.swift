import EchoLink
import EchoWire

extension HostService {
  // This Mac's routes and its own user's other Macs, from one ask of Tailscale as a session starts, unless its last
  // answer is recent; nil when Tailscale gave none. Sessions starting together share one ask, and one that ends stops
  // waiting without ending the ask.
  func tailnetAnswer() async -> TailnetAnswer? {
    if let tailnetHeard, elapsed() - tailnetHeard.at < Self.routesHold {
      return tailnetHeard.answer
    }
    let (answers, answer) = AsyncStream<TailnetAnswer?>.makeStream()
    if askingTailnet == nil {
      askingTailnet = []
      // Unstructured: the ask is shared by every session waiting on it, so none cancels it; it runs to its end on its
      // own, as Tailscale is given two seconds.
      Task { [tailnet, weak self] in
        let heard = await tailnet?.answer()
        await self?.tailnetAsked(heard)
      }
    }
    askingTailnet?.append(answer)
    for await heard in answers {
      return heard
    }
    return nil
  }

  func tailnetAsked(_ heard: TailnetAnswer?) {
    if let heard {
      tailnetHeard = (heard, elapsed())
    }
    for waiting in askingTailnet ?? [] {
      waiting.yield(heard)
      waiting.finish()
    }
    askingTailnet = nil
  }
}
