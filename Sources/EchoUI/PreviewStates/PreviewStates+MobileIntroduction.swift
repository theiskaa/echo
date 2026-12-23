#if DEBUG
  import SwiftUI

  /// The introduction's pages on iOS, with the words the app has for them.
  extension PreviewStates {
    static let introductionMenu = DrawnMenuState(
      share: "Share this Mac",
      pair: "Pair iPhone or iPad…",
      settings: "Settings…"
    )

    static let introductionMacSteps = [
      AttributedString(localized: "Open **Echo** on your Mac."),
      AttributedString(localized: "Choose **Share this Mac**, then **Continue**. It's in Echo's menu too."),
    ]

    static let introductionGet = "No Echo there yet? It's at echotail.net."
    static let introductionPair = "Pair"

    /// The rooms the page about the Mac has for its middle: a phone's, with the drawing and without, and a wide one.
    static let introductionMiddles = [
      PreviewSample(name: "phone", state: introductionMiddle(in: 3)),
      PreviewSample(name: "no drawing", state: introductionMiddle(in: 3, showsPicture: false)),
      PreviewSample(name: "wide", state: introductionMiddle(in: 7)),
    ]

    /// Two Macs found, and one that connects after its Pair was pressed.
    static let introductionNearby = [
      NearbyMacState(
        id: "studio",
        name: "Studio",
        detail: "On this network",
        symbol: MacIcon.macStudio.symbol,
        dot: .live,
        isDimmed: false,
        canPair: true
      ),
      NearbyMacState(
        id: "air",
        name: "MacBook Air in the living room",
        detail: "On this network",
        symbol: MacIcon.laptop.symbol,
        dot: .live,
        isDimmed: false,
        canPair: true
      ),
    ]
    static let introductionOpening = NearbyMacState(
      id: "opening",
      name: "Studio",
      detail: "Connecting…",
      symbol: MacIcon.macStudio.symbol,
      dot: .caution,
      isDimmed: false,
      canPair: false
    )

    /// Finding a Mac, as it has something in its middle.
    static let introductionFindings = [
      PreviewSample(name: "one", state: introductionFound([introductionNearby[0]])),
      PreviewSample(name: "some", state: introductionFound(introductionNearby)),
      PreviewSample(name: "opening", state: introductionFound([introductionOpening])),
      PreviewSample(name: "none", state: introductionNone),
    ]

    /// Every page of the introduction on iOS, each under the short name a debug build shows it by.
    static var mobileIntroductions: [PreviewSample<MobileIntroductionState>] {
      [
        PreviewSample(name: "intro-welcome", state: introductionHello),
        PreviewSample(name: "intro-on-mac", state: introductionOnMac),
        PreviewSample(name: "intro-asking", state: introductionAsking),
        PreviewSample(name: "intro-looking", state: introductionFirstLook),
        PreviewSample(name: "intro-found", state: introductionFound([introductionNearby[0]])),
        PreviewSample(name: "intro-found-some", state: introductionFound(introductionNearby)),
        PreviewSample(name: "intro-opening", state: introductionFound([introductionOpening])),
        PreviewSample(name: "intro-none", state: introductionNone),
        PreviewSample(name: "intro-refused", state: introductionRefused),
        PreviewSample(name: "intro-connecting", state: introductionPairing(connecting)),
        PreviewSample(name: "intro-code", state: introductionPairing(mobileCompare)),
        PreviewSample(name: "intro-waiting", state: introductionPairing(mobileMatched)),
        PreviewSample(name: "intro-not-allowed", state: introductionPairing(mobileNotAllowed)),
      ]
    }

    /// The window with a page of the introduction over the home that has no Mac.
    static func mobileIntroducing(_ page: MobileIntroductionState) -> MobileMainState {
      variant(mobileOpening) {
        $0.stage = .ground
        $0.introduction = page
      }
    }

    private static var introductionHello: MobileIntroductionState {
      MobileIntroductionState(
        frame: variant(introductionWelcome) {
          $0.line = "See your Mac's screen here, and use it with your fingers or a keyboard."
        }
      )
    }

    private static var introductionOnMac: MobileIntroductionState {
      MobileIntroductionState(
        frame: variant(introductionPage) {
          $0.step = .onMac
          $0.title = "First, on your Mac"
          $0.line = "Echo has to be open there too. Then it can be found from this \(SampleDevice.current.name)."
        },
        body: .onMac(steps: introductionMacSteps, menu: introductionMenu, get: introductionGet)
      )
    }

    private static var introductionAsking: MobileIntroductionState {
      MobileIntroductionState(
        frame: introductionFinding(
          .hidden,
          title: "Find your Mac",
          line: "On the same network, it shows here by itself. Or scan the code your Mac shows."
        )
      )
    }

    private static var introductionFirstLook: MobileIntroductionState {
      MobileIntroductionState(
        frame: introductionFinding(.looking, title: "Looking for your Mac", line: "On this network.")
      )
    }

    private static var introductionNone: MobileIntroductionState {
      MobileIntroductionState(
        frame: introductionFinding(
          .looking,
          title: "No Mac yet",
          line: "Echo keeps looking. On another network? Scan your Mac's code, with Tailscale on both."
        ),
        body: .noneYet(steps: introductionMacSteps)
      )
    }

    private static var introductionRefused: MobileIntroductionState {
      MobileIntroductionState(
        frame: variant(
          introductionFinding(
            .still,
            title: "Echo can't look around",
            line: "Local Network is off for Echo, so it can't find Macs on this network."
          )
        ) {
          $0.main = IntroductionButton(
            title: "Open Settings",
            event: .introduction(.openSystemSettings),
            isProminent: true
          )
        }
      )
    }

    private static func introductionFound(_ macs: [NearbyMacState]) -> MobileIntroductionState {
      MobileIntroductionState(
        frame: introductionFinding(
          .still,
          title: macs.count == 1 ? "Found a Mac" : "Found some Macs",
          line: "Pair with yours once. After that it's remembered."
        ),
        body: .found(
          macs,
          pair: introductionPair,
          takesReturn: macs.count == 1 && macs[0].canPair,
          notHere: "Not here? In Echo on your Mac, turn on Share this Mac.",
          look: lookAgain
        )
      )
    }

    private static func introductionPairing(_ message: ViewerMessage) -> MobileIntroductionState {
      MobileIntroductionState(
        frame: variant(introductionFrame(for: message)) { $0.step = .find },
        body: .pairing(message)
      )
    }

    private static func introductionFinding(
      _ mark: IntroductionFrameState.Mark,
      title: String,
      line: String
    ) -> IntroductionFrameState {
      variant(introductionLooking) {
        $0.step = .find
        $0.mark = mark
        $0.title = title
        $0.line = line
        $0.quiet = IntroductionButton(title: "Not Now", event: .introduction(.next))
      }
    }

    private static func introductionMiddle(in room: Int, showsPicture: Bool = true) -> IntroductionMiddle {
      introductionRooms[room].middle(inHalves: true, showsPicture: showsPicture, isUnderMark: false).room
    }
  }
#endif
