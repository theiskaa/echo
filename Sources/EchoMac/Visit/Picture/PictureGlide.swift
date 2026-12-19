import AppKit
import EchoFront
import QuartzCore

/// The picture moving by itself at 100% while the pointer rests near the visible part's edge, for as long as it stays
/// there, on the screen's own refresh.
final class PictureGlide: NSObject {
  private weak var view: NSView?
  private let isOn: () -> Bool
  private let moved: (CGPoint) -> Void
  private let gliding: (Bool) -> Void
  private var edge = EdgeGlide()
  private var link: CADisplayLink?
  // Where the pointer last was, in the window: still while the picture glides under it, so its place on the picture
  // follows the glide.
  private var pointerInWindow: CGPoint?

  /// Creates it, still.
  ///
  /// - Parameters:
  ///   - view: The picture's view, in its scroll view.
  ///   - isOn: Whether the picture may glide now: at 100%, while controlling.
  ///   - moved: Called with the pointer's place in the view, as the picture moved under it.
  ///   - gliding: Called as a glide starts, with true, and as it stops, with false.
  init(
    view: NSView,
    isOn: @escaping () -> Bool,
    moved: @escaping (CGPoint) -> Void,
    gliding: @escaping (Bool) -> Void
  ) {
    self.view = view
    self.isOn = isOn
    self.moved = moved
    self.gliding = gliding
  }

  /// The pointer moved: the picture glides while it is near the visible part's edge, and stops once it isn't.
  ///
  /// - Parameters:
  ///   - point: Where the pointer is, in the view.
  ///   - inWindow: Where it is in the window.
  func follow(_ point: CGPoint, inWindow: CGPoint) {
    guard let view else {
      return
    }
    pointerInWindow = inWindow
    edge = EdgeGlide(pointer: point, shown: view.visibleRect)
    if !edge.isGliding {
      stop()
    } else if link == nil {
      link = view.displayLink(target: self, selector: #selector(step))
      link?.add(to: .main, forMode: .common)
      gliding(true)
    }
  }

  /// Stops the glide, if one is under way.
  func stop() {
    guard let link else {
      return
    }
    link.invalidate()
    self.link = nil
    gliding(false)
  }

  @objc private func step(_ link: CADisplayLink) {
    guard let view, isOn() else {
      stop()
      return
    }
    let offset = edge.offset(over: CGFloat(link.targetTimestamp - link.timestamp))
    let before = view.visibleRect
    var shown = before
    shown.origin.x += offset.dx
    shown.origin.y += offset.dy
    view.scrollToVisible(shown)
    // At the picture's edge there is nowhere left to go.
    guard view.visibleRect != before else {
      stop()
      return
    }
    if let pointerInWindow {
      moved(view.convert(pointerInWindow, from: nil))
    }
  }
}
