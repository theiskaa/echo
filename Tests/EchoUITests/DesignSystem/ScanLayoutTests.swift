import CoreGraphics
import Testing

@testable import EchoUI

struct ScanLayoutTests {
  @Test("a part of the scan drawing keeps its place and shape at the width the drawing has")
  func drawn() {
    let half = ScanLayout.drawn(ScanLayout.code, in: ScanLayout.figure.width / 2)
    #expect(half == ScanLayout.code.applying(CGAffineTransform(scaleX: 0.5, y: 0.5)))
    #expect(ScanLayout.drawn(ScanLayout.code, in: ScanLayout.figure.width) == ScanLayout.code)
  }

  @Test("every part of the scan drawing stands inside its room")
  func partsInside() {
    let room = CGRect(origin: .zero, size: ScanLayout.figure)
    let parts =
      [ScanLayout.mac, ScanLayout.sheet, ScanLayout.code, ScanLayout.phone, ScanLayout.phoneScreen, ScanLayout.finder]
      + ScanLayout.modules
    for part in parts {
      #expect(room.contains(part))
    }
  }
}
