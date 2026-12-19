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

    private static func nearby(_ name: String, symbol: String, detail: String, canPair: Bool) -> NearbyMacState {
      NearbyMacState(
        id: name,
        name: name,
        detail: detail,
        symbol: symbol,
        dot: canPair ? .live : nil,
        isDimmed: !canPair,
        canPair: canPair
      )
    }

    /// Two Macs found nearby, one that can be paired now and one that can't.
    static let nearbyMacs = NearbyMacsState(
      heading: "Nearby Macs",
      pair: "Pair",
      macs: [
        nearby("Studio", symbol: "macstudio", detail: "Sharing", canPair: true),
        nearby("Mac mini", symbol: "macmini", detail: "Not sharing", canPair: false),
      ],
      note: nil
    )

    private static let nearbyNoneNote = NearbyNoteState(
      title: "No Macs nearby",
      detail:
        "On your other Mac, open Echo and turn on Share this Mac. It shows up here when both are on Tailscale or the "
        + "same network.",
      openSetup: "Open Setup",
      lookAgain: "Look Again"
    )

    /// A look under way, so Look Again waits.
    static var nearbySearching: NearbyNoteState {
      var note = nearbyNoneNote
      note.title = "Looking for Macs…"
      note.lookAgain = nil
      return note
    }

    /// No key to look with, which a look can't help.
    static var nearbyNoKey: NearbyNoteState {
      var note = nearbyNoneNote
      note.lookAgain = nil
      return note
    }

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
      page.nearby.note = nearbyNoKey
      return page
    }

    /// The page while this Mac isn't shared.
    static var pairPageSharingOff: PairPageState {
      var page = pairPage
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
