import EchoFront
import EchoHost
import EchoLink
import Foundation

extension HostState {
  /// The key of the Mac ``using(controls:noPicture:noControl:hears:transferred:)`` makes, which ``renamed`` names.
  static let usingKey = KeyHash(bytes: Data("work".utf8))

  /// The person's names, with the Mac using this one renamed "Desk".
  static var renamed: MacLooks {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: ListedMac.choiceID(key: usingKey))
    return looks
  }

  /// A Mac named "work" using this one, as the service says it.
  ///
  /// - Parameters:
  ///   - controls: Whether it may control this Mac.
  ///   - noPicture: Whether Screen Recording is off here, so it sees nothing.
  ///   - noControl: Whether Accessibility is off here, so it can't control.
  ///   - hears: Whether it hears this Mac's sound.
  ///   - transferred: What it last dropped here or took from here.
  /// - Returns: The state.
  static func using(
    controls: Bool,
    noPicture: Bool = false,
    noControl: Bool = false,
    hears: Bool = false,
    transferred: Transferred? = nil
  ) -> HostState {
    var host = HostState()
    host.viewer = "work"
    host.viewerKey = usingKey
    host.viewerMayControl = controls
    host.pictureBlocked = noPicture
    host.controlBlocked = noControl
    host.viewerHears = hears
    host.transferred = transferred
    return host
  }

  /// A Mac or device asking to use this one.
  ///
  /// - Parameter request: What it asks with.
  /// - Returns: The state.
  static func asking(_ request: PairingRequest) -> HostState {
    var host = HostState()
    host.request = request
    return host
  }
}
