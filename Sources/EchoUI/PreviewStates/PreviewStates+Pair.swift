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
    static var pairCardSharingOff: PairCardState {
      var card = pairCard
      card.line = "Turn on Share this Mac to pair."
      card.action = PairCardAction(title: "Turn On", kind: .turnOn)
      return card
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
    static var pairPageNone: PairPageState {
      var page = pairPage
      page.nearby.macs = []
      page.nearby.note = nearbyNoneNote
      return page
    }

    /// The page while a look is under way and none is found yet.
    static var pairPageSearching: PairPageState {
      var page = pairPageNone
      page.nearby.note = nearbySearching
      return page
    }

    /// The page with no key to look with.
    static var pairPageNoKey: PairPageState {
      var page = pairPageNone
      page.card.line =
        "Echo couldn't read or make this Mac's key in the Keychain. Restart this Mac and log in, then open Echo again."
      page.card.action = nil
      page.nearby.note = nearbyNoKey
      return page
    }

    /// The page while this Mac isn't shared.
    static var pairPageSharingOff: PairPageState {
      var page = pairPage
      page.card = pairCardSharingOff
      return page
    }

    /// The page with no Mac nearby while this Mac isn't shared, as the sidebar of the empty window says.
    static var pairPageNoneSharingOff: PairPageState {
      var page = pairPageNone
      page.card = pairCardSharingOff
      return page
    }

    static let pairPages = [
      PreviewSample(name: "Macs nearby", state: pairPage),
      PreviewSample(name: "None nearby", state: pairPageNone),
      PreviewSample(name: "Looking", state: pairPageSearching),
      PreviewSample(name: "No key", state: pairPageNoKey),
      PreviewSample(name: "Sharing off", state: pairPageSharingOff),
    ]
  }
#endif
