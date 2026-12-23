import EchoModel

/// The introduction's frame as both front ends say it: the welcome, a page with its way back, and a Mac being paired,
/// whose words and buttons are its message's. Pure.
package enum IntroductionPresenter {
  /// The first page.
  ///
  /// - Parameter line: What Echo does on this device, under the title.
  /// - Returns: The frame: Get Started, Skip for now under it, no way back.
  package static func welcome(line: String) -> IntroductionFrameState {
    IntroductionFrameState(
      step: .welcome,
      mark: .welcome,
      title: IntroductionWords.welcome,
      line: line,
      main: IntroductionButton(
        title: IntroductionWords.getStarted,
        event: .introduction(.next),
        isProminent: true,
        takesReturn: true
      ),
      quiet: IntroductionButton(title: IntroductionWords.skip, event: .introduction(.skip))
    )
  }

  /// A page after the first: Back at its corner, which Esc presses too.
  ///
  /// - Parameters:
  ///   - step: Which page.
  ///   - mark: Where Echo's mark stands; small over the title unless given.
  ///   - title: The page's title.
  ///   - line: The line under it.
  ///   - note: The small line under the page's middle, if any.
  ///   - main: The capsule at the foot, if any.
  ///   - quiet: The words under it, if any.
  /// - Returns: The frame.
  package static func page(
    _ step: IntroductionStep,
    mark: IntroductionFrameState.Mark = .small,
    title: String,
    line: String,
    note: String? = nil,
    main: IntroductionButton? = nil,
    quiet: IntroductionButton? = nil
  ) -> IntroductionFrameState {
    IntroductionFrameState(
      step: step,
      mark: mark,
      title: title,
      line: line,
      note: note,
      main: main,
      quiet: quiet,
      back: back(.introduction(.back)),
      escape: .introduction(.back)
    )
  }

  /// A page's button that goes on: Continue or Done in the accent colour, pressed by Return; Not Now grey, never.
  ///
  /// - Parameters:
  ///   - title: Its title.
  ///   - ready: Whether everything the page asks for is there, so going on is the answer.
  /// - Returns: The button.
  package static func onward(_ title: String, ready: Bool) -> IntroductionButton {
    IntroductionButton(title: title, event: .introduction(.next), isProminent: ready, takesReturn: ready)
  }

  /// The frame while a Mac is paired from a page, and the message its middle draws; nil until the visit has a message,
  /// and for its picture.
  ///
  /// The title, the line and the buttons are the message's own. One with no button gets the visit's way out, Cancel or
  /// Disconnect, which the app has in the header the page covers. An answer to a code is never pressed by Return, and
  /// only a code has Back: without it, someone who pressed Pair on a stranger's Mac could only leave by saying the
  /// codes differ.
  ///
  /// - Parameters:
  ///   - visit: The visit as shown.
  ///   - step: The page it began on.
  /// - Returns: The frame and the message.
  package static func pairing(
    _ visit: VisitShown,
    on step: IntroductionStep
  ) -> (frame: IntroductionFrameState, message: ViewerMessage)? {
    guard let message = visit.chrome.message else {
      return nil
    }
    let comparing = message.code != nil
    let main = message.action.map { action in
      IntroductionButton(
        title: action.title,
        event: .viewer(action.event),
        isProminent: action.isDefault,
        takesReturn: action.isDefault && !comparing
      )
    }
    let leave = visit.chrome.trailing.map { IntroductionButton(title: $0, event: .viewer(.leave)) }
    let quiet = message.secondary.map { IntroductionButton(title: $0.title, event: .viewer($0.event)) }
    let waits = message.isBusy || (visit.pairing && !comparing)
    let frame = IntroductionFrameState(
      step: step,
      mark: waits ? .waiting : .hidden,
      title: message.title,
      line: message.body,
      main: main,
      quiet: quiet ?? (main == nil ? leave : nil),
      back: comparing ? back(.viewer(.leave)) : nil,
      escape: .viewer(message.escape ?? .leave)
    )
    return (frame, message)
  }

  private static func back(_ event: MainEvent) -> IntroductionButton {
    IntroductionButton(title: IntroductionWords.back, event: event)
  }
}
