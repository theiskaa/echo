import EchoTestSupport
import EchoUI
import Testing

@testable import EchoMobile

extension MobileController {
  /// Taps They Match once the visit shows it, and again until a tap is taken: the button can be drawn a moment before
  /// the question it answers is asked, and a tap before that answers nothing, as the button stays for the next.
  ///
  /// - Parameter sourceLocation: Where the wait is, for the issue when the button never shows or no tap is taken.
  func matchCodes(sourceLocation: SourceLocation = #_sourceLocation) async {
    let taken = {
      guard self.stage?.visit.shown?.chrome.message?.action?.event == .codesMatch else {
        return false
      }
      self.send(.main(.viewer(.codesMatch)))
      return self.stage?.visit.shown?.chrome.message?.action?.event != .codesMatch
    }
    await eventually(taken, sourceLocation: sourceLocation)
  }
}
