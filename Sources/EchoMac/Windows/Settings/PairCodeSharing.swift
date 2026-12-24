import EchoLink
import EchoWire

/// This Mac's sharing as the sheet that pairs an iPhone or iPad needs it: whether it is on, the device that waits for
/// Allow, whether the person is here to scan or to allow, and the invites its codes carry.
struct PairCodeSharing {
  /// Whether this Mac is shared and listens: turned on while the last Stop still holds, it doesn't yet.
  var isOn: () -> Bool
  /// Starts sharing the person chose that still waits for the introduction, as a code is asked for.
  var start: () -> Void = {}
  /// The device that scanned a code and waits for Allow, if one does.
  var asking: () -> PairingRequest?
  /// Whether the person left this Mac, as when its screen locks.
  var isAway: () -> Bool
  /// A new invite, for the code shown from now; nil while this Mac isn't shared, or a code would say nowhere to dial.
  var newInvite: () async -> Invite?
  /// Ends every invite: no code is good from now.
  var endInvites: () -> Void
  /// Whether this Mac keeps too much to let a device in, so no code is made.
  var isFull: () -> Bool = { false }
  /// Whether Echo is closed for an update: no invite is good while it is, nor once it opens again.
  var isClosed: () -> Bool
  /// Sets whether the device that waits for Allow may hear this Mac once allowed.
  var letHear: (Bool) -> Void = { _ in }
  /// Sets whether the device that waits for Allow may unlock this Mac from its lock screen once allowed.
  var letUnlock: (Bool) -> Void = { _ in }

  /// Whether a code may show: this Mac is shared and listens, and Echo isn't closed for an update.
  var takesCodes: Bool {
    isOn() && !isClosed()
  }

  /// The app's own sharing.
  ///
  /// - Parameters:
  ///   - echo: The app's state.
  ///   - presence: Whether the person is at this Mac.
  /// - Returns: The sharing read from them.
  static func live(_ echo: EchoController, presence: Presence) -> PairCodeSharing {
    PairCodeSharing(
      isOn: { echo.sharing && echo.host.isListening },
      start: { echo.startChosenSharing() },
      asking: { AllowRule.scanned(echo.host.request) },
      isAway: { presence.isAway },
      newInvite: { await echo.newInvite() },
      endInvites: { echo.endInvites() },
      isFull: { echo.isFull },
      isClosed: { echo.isClosed },
      letHear: { echo.send(.promptHear($0)) },
      letUnlock: { echo.send(.promptUnlock($0)) }
    )
  }
}
