import CoreGraphics
import EchoUI

/// What the stage's input has the talk under way do (``StageInput/talk``).
struct TalkUnderWay {
  /// Ends it as the person asks with a hardware key, or with no end as the visit it is on is over.
  let end: (TalkEnd?) -> Void
  /// Has last words that still settle go to the Mac as they are, before what is typed or clicked next; nil once they
  /// went.
  var settle: (() -> Void)?
  /// Has the word at a point of the window fixed while the microphone is open: whether a word stands there. The words
  /// on the pad take no touch themselves, as a finger moves the pointer over them too.
  let fixWord: (CGPoint) -> Bool
}
