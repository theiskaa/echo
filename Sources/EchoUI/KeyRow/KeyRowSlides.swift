import SwiftUI

/// On ⌘ in a middle of the keys row that scrolls, its slide (``KeyRowSlide``), which tells the middle where the finger
/// is and how its touch ended; nothing on any other key, or on a Mac, which has no keys row.
struct KeyRowSlides: ViewModifier {
  let cap: KeyRowCap
  let hold: Duration
  let waiting: KeyRowWaiting

  func body(content: Content) -> some View {
    #if os(iOS)
      if cap.commands != nil {
        content.gesture(
          KeyRowSlide(hold: hold) { point in
            waiting.slide(cap.key, point)
          } ended: { lifted in
            waiting.slid(cap.key, lifted)
          }
        )
      } else {
        content
      }
    #else
      content
    #endif
  }
}
