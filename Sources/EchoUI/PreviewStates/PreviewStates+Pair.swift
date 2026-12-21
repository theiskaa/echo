#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// This Mac's card while it is shared.
    static let pairCard = PairCardState(
      title: "Pair iPhone or iPad",
      line: "Show a code on this Mac, then scan it with Echo on your iPhone or iPad.",
      action: PairCardAction(title: "Show Code", kind: .showCode)
    )

    /// This Mac's card while it isn't shared, which a code needs.
    static let pairCardSharingOff = variant(pairCard) { card in
      card.line = "Turn on Share this Mac to pair."
      card.action = PairCardAction(title: "Turn On", kind: .turnOn)
    }

    private static func nearby(_ mac: PanelMac) -> NearbyMacState {
      NearbyMacState(
        id: mac.id,
        name: mac.name,
        detail: mac.detail,
        symbol: mac.symbol,
        dot: mac.dot,
        isDimmed: mac.isDimmed,
        canPair: mac.reach == .open
      )
    }

    /// The Macs the sidebar lists, found nearby: the ones that can be paired now, and one that can't.
    static let nearbyMacs = NearbyMacsState(
      heading: "Nearby Macs",
      pair: "Pair",
      macs: sidebarMacs.map(nearby),
      note: nil
    )

    private static let nearbyNoneNote = NearbyNoteState(
      line: "To pair another Mac, turn on Share this Mac on it.",
      isLooking: false,
      action: NearbyNoteAction(title: "Look Again", kind: .lookAgain)
    )

    /// A look under way, so there is no link.
    static let nearbySearching = NearbyNoteState(line: "Looking for Macs…", isLooking: true, action: nil)

    /// No key to look with.
    static let nearbyNoKey = NearbyNoteState(
      line: "Echo can't look for Macs without this Mac's key.",
      isLooking: false,
      action: nil
    )

    static let nearbyNotes = [nearbyNoneNote, nearbySearching, nearbyNoKey]

    /// The page with two Macs nearby.
    static let pairPage = PairPageState(card: pairCard, nearby: nearbyMacs)

    /// The page with no Mac nearby.
    static let pairPageNone = variant(pairPage) { page in
      page.nearby.macs = []
      page.nearby.note = nearbyNoneNote
    }

    /// The page while a look is under way and none is found yet.
    static let pairPageSearching = variant(pairPageNone) { $0.nearby.note = nearbySearching }

    /// The page with no key to look with.
    static let pairPageNoKey = variant(pairPageNone) { page in
      page.card.line =
        "Echo couldn't read or make this Mac's key in the Keychain. Restart this Mac and log in, then open Echo again."
      page.card.action = nil
      page.nearby.note = nearbyNoKey
    }

    /// The page while this Mac isn't shared.
    static let pairPageSharingOff = variant(pairPage) { $0.card = pairCardSharingOff }

    /// The page with no Mac nearby while this Mac isn't shared, as the sidebar of the empty window says.
    static let pairPageNoneSharingOff = variant(pairPageNone) { $0.card = pairCardSharingOff }

    static let pairPages = [
      PreviewSample(name: "Macs nearby", state: pairPage),
      PreviewSample(name: "None nearby", state: pairPageNone),
      PreviewSample(name: "Looking", state: pairPageSearching),
      PreviewSample(name: "No key", state: pairPageNoKey),
      PreviewSample(name: "Sharing off", state: pairPageSharingOff),
    ]
  }
#endif
