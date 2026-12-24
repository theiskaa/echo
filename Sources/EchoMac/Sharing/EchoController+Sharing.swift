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

  /// Whether sharing the person chose waits for the introduction: it says itself on this network, which brings up
  /// macOS's Local Network question as a look does, so the first time it doesn't start on a page before the one that
  /// says why.
  var sharingWaits: Bool {
    let introduction = preferences.shared.introduction
    return !preferences.hasShared && introduction.step != nil && !introduction.mayLook
  }

  /// Starts the sharing the person chose on the introduction, unless it did: as the page it waits for comes, or as they
  /// ask for a code before it, which only a Mac that listens can show.
  func startChosenSharing() {
    if preferences.shareThisMac, !preferences.hasShared {
      send(.share(true))
    }
  }

  /// Whether this copy shares as the person chose, so a copy an update opened may take over from the one before: not
  /// when their choices couldn't be read, nor when sharing is on and couldn't start, as without this Mac's key.
  var sharesAsChosen: Bool {
    !preferences.choicesUnread && (!preferences.shareThisMac || service != nil || sharingWaits)
  }

  /// Whether this copy may take over from the copy an update replaces, by what that copy said of its sharing: only when
  /// it recovered the same choice, and listens whenever that copy shared, unless it waits (``sharingWaits``), as after
  /// one that shared but never kept that it had; never when what it said can't be read; and with no word from it, as
  /// from an older copy, when it shares as chosen (``sharesAsChosen``).
  ///
  /// - Parameter handed: What the copy before it said, as the install committed.
  /// - Returns: Whether it may say it is ready.
  func takesOver(_ handed: HandedSharing) -> Bool {
    switch handed {
    case .unsaid:
      sharesAsChosen
    case .unreadable:
      false
    case .said(let before):
      !preferences.choicesUnread && preferences.shareThisMac == before.chosen
        && (!before.serving || host.isListening || sharingWaits)
    }
  }

  /// Before Echo quits: the Mac using this one is told the session ended and its held keys are let go, and a visit
  /// open here lets go too, so quitting never leaves a key down on either Mac.
  func prepareToQuit() async {
    async let visit: Void? = viewer?.visit.leave()
    async let shared: Void = lifetime.stopAndWait()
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
