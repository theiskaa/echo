import SwiftUI

extension PictureLook {
  /// The sizes as the design system has them, which both front ends hand to the picture's rules.
  public static let tokens = PictureLook(
    caretClearance: CaretRoom.clearance,
    caretZone: CaretRoom.zone,
    soundInset: ViewerLayout.soundInset,
    soundButton: ViewerLayout.soundButton,
    map: ZoomHintLook.map,
    mapInset: ZoomHintLook.mapInset
  )
}
