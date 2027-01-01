#if DEBUG
  import SwiftUI

  /// The introduction's pages, with words of the previews' own: the real ones are the front ends'.
  extension PreviewStates {
    static let introductionStops = [0, 1].map { IntroductionWay.Stop(place: $0, isPairing: false) }

    static let introductionWelcome = IntroductionFrameState(
      step: .welcome,
      title: "Welcome to Echo",
      line: "See and use your other devices from this one, and this one from them.",
      main: IntroductionButton(
        title: "Get Started",
        event: .introduction(.next),
        isProminent: true,
        takesReturn: true
      ),
      quiet: IntroductionButton(title: "Not Now", event: .introduction(.skip))
    )

    /// A page with a way back, and its two cards.
    static let introductionPage = IntroductionFrameState(
      step: .use,
      place: 1,
      title: "How will you use it?",
      line: "You can change this later in Settings.",
      main: IntroductionButton(title: "Continue", event: .introduction(.next), isProminent: true, takesReturn: true),
      back: introductionBack,
      escape: .introduction(.back),
      steps: introductionSteps(at: 1)
    )

    /// The same with a note under its cards, and a main button that isn't the thing to do.
    static let introductionNoted = variant(introductionPage) {
      ($0.step, $0.place) = (.add, 3)
      $0.title = "Let your devices in"
      $0.line = "The system asks you to turn these on yourself. Echo waits here."
      $0.note = "While it’s locked, only devices allowed to unlock it can use it. While it’s asleep, none can."
      $0.main = IntroductionButton(title: "Not Now", event: .introduction(.next))
      $0.steps = introductionSteps(at: 2)
    }

    /// Looking for a Mac, with nothing to press but the two ways round it.
    static let introductionLooking = variant(introductionNoted) {
      $0.title = "Find your devices"
      $0.line = "Keep Echo open on the device you want to see. It shows up here by itself."
      $0.note = nil
      $0.main = IntroductionButton(title: "Other Ways to Add a Device", event: .introduction(.otherWays))
      $0.quiet = IntroductionButton(title: "Not Now", event: .introduction(.skip))
    }

    static let introductionCards = [
      IntroductionLine(title: "Share it", detail: "Your other devices can see and use it, and it can open others."),
      IntroductionLine(title: "Only see other devices", detail: "Open them from here. Nothing on it is shared."),
    ]

    static let introductionConnecting = introductionFrame(for: connecting)

    /// Every message pairing goes through that has something in the middle, as this system says it.
    static var introductionMessages: [ViewerMessage] {
      Platform.pick(
        mac: [compare, matched, notAllowed, lostPairing],
        mobile: [mobileCompare, mobileMatched, mobileNotAllowed, mobileLostPairing]
      )
    }

    /// The frame a message is shown in, over the page pairing began on.
    static func introductionFrame(for message: ViewerMessage) -> IntroductionFrameState {
      let waits = message.isBusy || message.done != nil
      let cancel = IntroductionButton(title: "Cancel", event: .viewer(.leave))
      return IntroductionFrameState(
        step: .add,
        place: 3,
        isBusy: message.isBusy,
        title: message.title,
        line: message.body,
        main: message.action.map {
          IntroductionButton(title: $0.title, event: .viewer($0.event), isProminent: true)
        },
        quiet: waits ? cancel : message.secondary.map { IntroductionButton(title: $0.title, event: .viewer($0.event)) },
        back: message.code == nil ? nil : introductionBack,
        escape: .viewer(message.escape ?? .leave)
      )
    }

    /// The marks at the foot of a page, of three.
    static func introductionSteps(at present: Int) -> IntroductionSteps {
      IntroductionSteps(present: present, count: 3, spoken: "Step \(present) of 3")
    }

    /// The room a page's middle has on a phone.
    static let introductionPhone = introductionRooms[3].middle(showsPicture: true)

    /// The rooms the introduction is looked at in: the Mac's least window, a small one and the first; an iPhone,
    /// upright and on its side; an iPad; and iPhone Duo's cover and inside.
    static let introductionRooms = [
      IntroductionRoom(size: CGSize(width: 480, height: 360), rules: .mac),
      IntroductionRoom(size: CGSize(width: 700, height: 570), rules: .mac),
      IntroductionRoom(size: CGSize(width: 1120, height: 728), rules: .mac),
      IntroductionRoom(size: CGSize(width: 402, height: 874), rules: .mobile),
      IntroductionRoom(size: CGSize(width: 874, height: 402), rules: .mobile),
      IntroductionRoom(size: CGSize(width: 1180, height: 820), rules: .mobile),
      IntroductionRoom(size: CGSize(width: 466, height: 678), rules: .mobile),
      IntroductionRoom(size: CGSize(width: 951, height: 669), rules: .mobile),
    ]

    private static let introductionBack = IntroductionButton(title: "Back", event: .introduction(.back))
  }
#endif
