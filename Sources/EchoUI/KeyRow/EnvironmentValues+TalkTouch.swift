import SwiftUI

extension EnvironmentValues {
  /// Where a tap on the pad finds the words the person says, which the device brings (``TalkTouch``); nil where none
  /// does.
  @Entry public var talkTouch: TalkTouch?
}
