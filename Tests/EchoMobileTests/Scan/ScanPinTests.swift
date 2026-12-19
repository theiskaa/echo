import Testing

@testable import EchoMobile

@MainActor
struct ScanPinTests {
  @Test("a launch scans the text it names, holds a read for the seconds it names, and asks nothing without either")
  func pin() {
    let scan = ScanPin(arguments: ["scan": "code"])
    #expect(scan?.text == "code")
    #expect(scan?.hold == .zero)
    let held = ScanPin(arguments: ["holdScan": "2.5"])
    #expect(held?.text == nil)
    #expect(held?.hold == .milliseconds(2500))
    #expect(ScanPin(arguments: [:]) == nil)
    #expect(ScanPin(arguments: ["holdScan": "soon"]) == nil)
  }
}
