import EchoLink
import EchoWire

/// This Mac's sharing as the sheet that pairs an iPhone or iPad needs it: whether it is on, the device that waits for
/// Allow, whether the person is here to scan or to allow, and the invites its codes carry.
struct PairCodeSharing {
  /// Whether this Mac is shared.
  var isOn: () -> Bool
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

  /// The app's own sharing.
  ///
  /// - Parameters:
  ///   - echo: The app's state.
  ///   - presence: Whether the person is at this Mac.
  /// - Returns: The sharing read from them.
  static func live(_ echo: EchoController, presence: Presence) -> PairCodeSharing {
    PairCodeSharing(
      isOn: { echo.sharing },
      asking: { SettingsPresenter.scan(echo.host.request) },
      isAway: { presence.isAway },
      newInvite: { await echo.newInvite() },
      endInvites: { echo.endInvites() },
      isFull: { echo.isFull }
    )
  }
}
