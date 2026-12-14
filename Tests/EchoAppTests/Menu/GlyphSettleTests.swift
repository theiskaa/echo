import AppKit
import EchoUI
import QuartzCore
import Testing

@testable import EchoApp

@MainActor
struct GlyphSettleTests {
  @Test("breathing that stops for a dim state eases down to it from where it was, never up to full and back")
  func breathingSettlesWhereTheStateRests() {
    let view = NSView(frame: NSRect(x: 0, y: 0, width: 20, height: 20))
    // Never shown: Core Animation still runs the view's layer in it.
    let window = NSWindow(contentRect: view.frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = view
    view.wantsLayer = true
    let breathe = CABasicAnimation(keyPath: "opacity")
    breathe.fromValue = 0.6
    breathe.toValue = 0.6
    breathe.duration = 10
    view.layer?.add(breathe, forKey: "breathe")
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
    view.settle("breathe", to: Motion.glyphNotShared)
    var opacities: [Float] = []
    let end = Date(timeIntervalSinceNow: Motion.glyphSettle + 0.15)
    while Date() < end {
      RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01))
      if let shown = view.layer?.presentation() {
        opacities.append(shown.opacity)
      }
    }
    #expect(!opacities.isEmpty)
    #expect(opacities.allSatisfy { $0 <= 0.61 })
    #expect(abs(Double(opacities.last ?? 0) - Motion.glyphNotShared) < 0.01)
    window.close()
  }
}
