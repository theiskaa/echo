import EchoLink
import EchoWire

extension HostService {
  // This Mac's routes: asked of Tailscale as a session starts, unless its last answer is recent; nil when Tailscale
  // gave none. Sessions starting together share one ask, and one that ends stops waiting without ending the ask.
  func ownRoutes() async -> [TailnetRoute]? {
    if let routes, elapsed() - routes.at < Self.routesHold {
      return routes.list
    }
    let (answers, answer) = AsyncStream<[TailnetRoute]?>.makeStream()
    if askingRoutes == nil {
      askingRoutes = []
      // Unstructured: the ask is shared by every session waiting on it, so none cancels it; it runs to its end on its
      // own, as Tailscale is given two seconds.
      Task { [tailnet, weak self] in
        let list = await tailnet?.routes()
        await self?.routesAsked(list)
      }
    }
    askingRoutes?.append(answer)
    for await list in answers {
      return list
    }
    return nil
  }

  func routesAsked(_ list: [TailnetRoute]?) {
    if let list {
      routes = (list, elapsed())
    }
    for waiting in askingRoutes ?? [] {
      waiting.yield(list)
      waiting.finish()
    }
    askingRoutes = nil
  }
}
