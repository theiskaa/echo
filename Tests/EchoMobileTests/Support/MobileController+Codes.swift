import EchoTestSupport
import EchoUI
import Testing

@testable import EchoMobile

extension MobileController {
  /// Taps They Match once, as soon as the visit shows it, as a person does: a tap before its question is asked still
  /// answers it.
  ///
  /// - Parameter sourceLocation: Where the wait is, for the issue when the button never shows or the tap isn't taken.
  func matchCodes(sourceLocation: SourceLocation = #_sourceLocation) async {
    await eventually(
      { self.stage?.visit.shown?.chrome.message?.action?.event == .codesMatch },
      sourceLocation: sourceLocation
    )
    send(.main(.viewer(.codesMatch)))
    #expect(stage?.visit.shown?.chrome.message?.action?.event != .codesMatch, sourceLocation: sourceLocation)
  }
}
