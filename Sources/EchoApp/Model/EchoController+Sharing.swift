import EchoHost
import EchoLink
import EchoWire

extension EchoController {
  /// Whether Echo's own windows must drop posted input.
  ///
  /// - Parameters:
  ///   - sharing: Whether this Mac is shared.
  ///   - stopsUnderway: Services switched off whose sessions may still post until they end.
  /// - Returns: Whether posted input is dropped.
  static func guarding(sharing: Bool, stopsUnderway: Int) -> Bool {
    sharing || stopsUnderway > 0
  }

  /// Before Echo quits: the Mac using this one is told the session ended and its held keys are let go, and a visit
  /// open here lets go too, so quitting never leaves a key down on either Mac.
  func prepareToQuit() async {
    async let visit: Void? = viewer?.visit.leave()
    async let shared: Void? = service?.stop()
    _ = await (visit, shared)
  }

  /// A new invite, for the code the sheet that pairs an iPhone or iPad shows from now.
  ///
  /// - Returns: The invite, or nil while this Mac isn't shared, or has neither a local host name nor a route.
  func newInvite() async -> Invite? {
    await service?.newInvite()
  }

  /// Ends every invite, as that sheet closes: no code is good from now.
  func endInvites() {
    tell { await $0.endInvites() }
  }
}
