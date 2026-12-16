import EchoLink

extension HostService {
  /// A Mac connected: it is served, unless sharing closed for an app update, when it is turned away before a word.
  ///
  /// - Parameter link: The new link.
  func arrived(_ link: Link) async {
    guard !closedForUpdate else {
      await turnAway(link)
      return
    }
    await serve(link)
  }

  // A Mac that isn't let in is told it ended, which a viewer reads as a Stop, unless sharing closed for an app update:
  // then its link goes without a word, so it finds Echo here not answering, as it will once this copy quits, or tries
  // again, as after a drop, until the new copy lets it in.
  func turnAway(_ link: Link) async {
    if closedForUpdate {
      link.letGo(endedHere: true)
    } else {
      await HostSession.sayGoodbye(on: link, pause: pause)
    }
  }

  // A Mac that wasn't let in is given a moment to read its refusal, the last thing sent, before its link goes; at once
  // once sharing closed for an app update, which sends none.
  func sendAway(_ link: Link) async {
    if closedForUpdate {
      link.letGo(endedHere: true)
    } else {
      await HostSession.awaitClose(of: link, within: HostSession.goodbye, pause: pause)
    }
  }
}
