#if DEBUG
  import SwiftUI

  /// The introduction's pages on iOS, with the words the app has for them.
  extension PreviewStates {
    static let introductionLookingRow = IntroductionLine(
      title: "Looking for your devices…",
      detail: "On this network"
    )

    static let introductionHelp = FindingHelpState(
      title: "Not showing up?",
      steps: [
        AttributedString(localized: "Open **Echo** on the device you want to see."),
        AttributedString(
          localized: "Open **Echo’s menu** in the menu bar and turn on **\("Share this Mac".unbroken)**."
        ),
      ],
      get: "No Echo there yet? It’s\u{00A0}at\u{00A0}echotail.net."
    )

    static let introductionOff = FindingOffState(
      symbol: "wifi.exclamationmark",
      title: "Local Network is off",
      detail: "Echo needs it to find devices on this network.",
      openSettings: "Open Settings"
    )

    static let introductionPair = "Pair"
    static let introductionNotHere = "Don’t see yours?"

    /// Two Macs found, and one that connects after its Pair was pressed.
    static let introductionNearby = [
      NearbyMacState(
        id: "studio",
        name: "Everly’s MacBook Pro",
        detail: "On this network",
        symbol: MacIcon.laptop.symbol,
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
      name: "Everly’s MacBook Pro",
      detail: "Connecting…",
      symbol: MacIcon.laptop.symbol,
      dot: .caution,
      isDimmed: false,
      canPair: false
    )

    /// Finding a Mac, from the first look on.
    static let introductionFindings = [
      PreviewSample(name: "looking", state: introductionFirstLook),
      PreviewSample(name: "none", state: introductionNone),
      PreviewSample(name: "one", state: introductionFound([introductionNearby[0]])),
      PreviewSample(name: "some", state: introductionFound(introductionNearby)),
      PreviewSample(name: "opening", state: introductionFound([introductionOpening])),
      PreviewSample(name: "off", state: introductionRefused),
    ]

    /// Every page of the introduction on iOS, each under the short name a debug build shows it by.
    static var mobileIntroductions: [PreviewSample<MobileIntroductionState>] {
      [
        PreviewSample(name: "intro-welcome", state: introductionHello),
        PreviewSample(name: "intro-looking", state: introductionFirstLook),
        PreviewSample(name: "intro-none", state: introductionNone),
        PreviewSample(name: "intro-found", state: introductionFound([introductionNearby[0]])),
        PreviewSample(name: "intro-found-some", state: introductionFound(introductionNearby)),
        PreviewSample(name: "intro-opening", state: introductionFound([introductionOpening])),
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
          $0.line = "See and use your other devices from this \(SampleDevice.current.name)."
        }
      )
    }

    private static var introductionFirstLook: MobileIntroductionState {
      MobileIntroductionState(frame: introductionFinding, body: .looking(introductionLookingRow, help: nil))
    }

    private static var introductionNone: MobileIntroductionState {
      variant(introductionFirstLook) { $0.body = .looking(introductionLookingRow, help: introductionHelp) }
    }

    private static var introductionRefused: MobileIntroductionState {
      MobileIntroductionState(
        frame: variant(introductionFinding) {
          $0.title = "Echo can’t look around"
          $0.line = "Turn on Local Network, or add a device another way."
        },
        body: .off(introductionOff)
      )
    }

    private static func introductionFound(_ macs: [NearbyMacState]) -> MobileIntroductionState {
      MobileIntroductionState(
        frame: variant(introductionFinding) {
          $0.title = macs.count == 1 ? "Found a device" : "Found \(macs.count) devices"
          $0.line = "Pair with yours once. After that it’s remembered."
        },
        body: .found(
          macs,
          pair: introductionPair,
          takesReturn: macs.count == 1 && macs[0].canPair,
          notHere: introductionNotHere,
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

    private static var introductionFinding: IntroductionFrameState {
      variant(introductionLooking) {
        $0.step = .find
        $0.quiet = IntroductionButton(title: "Not Now", event: .introduction(.next))
      }
    }
  }
#endif
