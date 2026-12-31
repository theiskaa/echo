import EchoLink
import EchoWire
import Foundation

extension HostSession {
  // The longest a window's picture is waited for: ScreenCaptureKit may never answer. Not measured; a picture that comes
  // takes far less.
  private static let pictureLasts = Duration.seconds(2)

  /// Answers a viewer that asks what it can open here by name: the windows and the apps as soon as they are read, then
  /// the menu commands of the app in front where it wants them; only while it may control this Mac and the screen isn't
  /// locked, asked as each is read and again as it goes. The newest ask waiting is answered next.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func answerThings(_ wires: Wires) async throws(LinkError) {
    // One that takes the place of a session still letting go here may be asked first, and is asked only once.
    await wires.gate.released()
    for await wanted in wires.thingsWanted {
      let stops = wires.gate.stops
      guard wires.gate.goes(.keys, since: stops) else {
        continue
      }
      let things = await posting.here.things(wanted.ask)
      guard wires.gate.goes(.keys, since: stops) else {
        continue
      }
      try await link.control.send(.things(things))
      guard wanted.commands else {
        continue
      }
      let commands = await posting.here.commands(wanted.ask)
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

  /// Answers a viewer that asks for the picture of a window it was told of, as ``answerThings(_:)`` does; with none
  /// where there is none or it is too long in coming, as the viewer asks for the next only once one came.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func answerPictures(_ wires: Wires) async throws(LinkError) {
    let here = posting.here
    for await wanted in wires.picturesWanted {
      let stops = wires.gate.stops
      guard wires.gate.goes(.keys, since: stops) else {
        continue
      }
      let taken = try? await withDeadline(
        Self.pictureLasts,
        failure: LinkError.notOpened,
        cancelled: .closed,
        pause: waits.pause
      ) { () async throws(LinkError) -> Data? in
        await here.picture(wanted)
      }
      guard wires.gate.goes(.keys, since: stops) else {
        continue
      }
      try await link.control.send(.windowPicture(WindowPicture(answering: wanted, jpeg: taken ?? nil)))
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

  /// Where each window the viewer opened stands then goes to it, as ``unopened(_:)`` says what wasn't opened.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func windowsPlaced(_ wires: Wires) async throws(LinkError) {
    for await word in posting.windowsPlaced where wires.gate.may(.keys) {
      try await link.control.send(.windowPlaced(word))
    }
  }
}
