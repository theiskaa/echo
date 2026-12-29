import EchoLink
import EchoWire

extension HostSession {
  /// Answers a viewer that asks what it can open here by name: the windows and the apps as soon as they are read, then
  /// the menu commands of the app in front; only while it may control this Mac and the screen isn't locked, asked as
  /// each is read and again as it goes. The newest ask waiting is answered next.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func answerThings(_ wires: Wires) async throws(LinkError) {
    // One that takes the place of a session still letting go here may be asked first, and is asked only once.
    await wires.gate.released()
    for await ask in wires.thingsWanted {
      let stops = wires.gate.stops
      guard wires.gate.goes(.keys, since: stops) else {
        continue
      }
      let things = await posting.here.things(ask)
      guard wires.gate.goes(.keys, since: stops) else {
        continue
      }
      try await link.control.send(.things(things))
      let commands = await posting.here.commands(ask)
      guard wires.gate.goes(.keys, since: stops) else {
        continue
      }
      try await link.control.send(.commands(commands))
    }
  }

  /// Answers a viewer that asks for the icon of an app it was told of, as ``answerThings(_:)`` does.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func answerIcons(_ wires: Wires) async throws(LinkError) {
    for await wanted in wires.iconsWanted {
      let stops = wires.gate.stops
      guard wires.gate.goes(.keys, since: stops), let icon = await posting.here.icon(wanted),
        wires.gate.goes(.keys, since: stops)
      else {
        continue
      }
      try await link.control.send(.appIcon(icon))
    }
  }

  /// Everything the viewer named that wasn't opened goes back as such, while it may still control this Mac, the screen
  /// locked or not.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func unopened(_ wires: Wires) async throws(LinkError) {
    for await ask in posting.unopened where wires.gate.may(.keys) {
      try await link.control.send(.thingNotOpened(ThingNotOpened(ask: ask)))
    }
  }
}
