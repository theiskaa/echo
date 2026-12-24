import AppKit
import EchoUI
import SwiftUI

/// The speaker at the picture's top right, on the pane over the picture: it takes clicks only over itself, so a press
/// on it never reaches the other Mac, and the rest of the picture gets them as before. With no speaker it is hidden.
final class SoundButtonView: NSView {
  private static let muted = SoundButtonState(look: .muted, label: "", value: "")
  private let hosted: NSHostingView<SoundButton>
  private var shown: SoundButtonState?

  /// Creates the speaker, hidden.
  override init(frame: NSRect) {
    hosted = NSHostingView(rootView: SoundButton(state: Self.muted) { _ in })
    super.init(frame: frame)
    isHidden = true
    hosted.sizingOptions = []
    hosted.safeAreaRegions = []
    addSubview(hosted)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    nil
  }

  override func resizeSubviews(withOldSize oldSize: NSSize) {
    hosted.frame = bounds
  }

  /// Shows the speaker, or hides it with none, as in a pause: it keeps what it drew, so it is back as it was.
  ///
  /// - Parameters:
  ///   - state: The speaker, or nil for none.
  ///   - press: Plays the other Mac's sound (true), or mutes it (false).
  func show(_ state: SoundButtonState?, press: @escaping (Bool) -> Void) {
    guard state != shown else {
      return
    }
    shown = state
    isHidden = state == nil
    if let state {
      hosted.rootView = SoundButton(state: state, press: press)
    }
  }

  /// Hides the speaker as its visit ends, muted as every visit starts: one still waiting for sound would pulse on
  /// unseen, which took 3% of a core.
  func startOver() {
    show(nil) { _ in }
    hosted.rootView = SoundButton(state: Self.muted) { _ in }
  }

  /// Stands the speaker at the top right of `area`, at once.
  ///
  /// - Parameter area: The picture's area, in the superview.
  func place(in area: CGRect) {
    let side = ViewerLayout.soundButton
    let inset = ViewerLayout.soundInset
    // The pane counts y up from its foot, as the corner card stands at the area's least y.
    frame = CGRect(x: area.maxX - inset - side, y: area.maxY - inset - side, width: side, height: side)
  }
}
