import EchoLink
import Foundation
import Testing

@testable import EchoFront

struct UpdateWarningTests {
  private static let current = 4

  private static func mac(_ name: String, _ byte: UInt8, opened: Bool = true) -> PairedMac {
    PairedMac(
      name: name,
      address: opened ? "\(name).local" : nil,
      key: KeyHash(bytes: Data(repeating: byte, count: 32)),
      mayConnectHere: false
    )
  }

  private let studio = Self.mac("Studio", 1)
  private let office = Self.mac("Office", 2)
  private let attic = Self.mac("Attic", 3)
  private let visitor = Self.mac("Visitor", 4, opened: false)

  private func line(wire: Int?, paired: [PairedMac]?, looks: MacLooks = MacLooks(), heard: [String: Int]) -> String? {
    UpdateWarning.line(wire: wire, paired: paired, looks: looks, heard: heard, current: Self.current)
  }

  @Test("a release that speaks this build's wire, or doesn't say, warns of nothing")
  func sameWire() {
    let heard = [studio.choiceID: Self.current]
    #expect(line(wire: nil, paired: [studio], heard: heard) == nil)
    #expect(line(wire: Self.current, paired: [studio], heard: heard) == nil)
  }

  @Test("a newer wire names the Macs last opened on an older one, by the name chosen here, in the order paired")
  func namesMacsBehind() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: office.choiceID)
    let heard = [
      studio.choiceID: Self.current,
      office.choiceID: Self.current - 1,
      attic.choiceID: Self.current + 1,
      visitor.choiceID: Self.current,
    ]
    let paired = [studio, office, attic, visitor]
    #expect(UpdateWarning.behind(Self.current + 1, paired: paired, looks: looks, heard: heard) == ["Studio", "Desk"])
    #expect(line(wire: Self.current + 1, paired: [studio], heard: heard) == UpdateWarningWords.named(["Studio"]))
  }

  @Test("with no Mac known to be behind, the warning still says the Macs opened from here need the update")
  func noneKnown() {
    let heard = [attic.choiceID: Self.current + 1]
    #expect(line(wire: Self.current + 1, paired: [studio, attic], heard: heard) == UpdateWarningWords.everyMac)
  }

  @Test("while the paired Macs aren't known, a newer wire still warns that they may need it")
  func unknown() {
    #expect(line(wire: Self.current + 1, paired: nil, heard: [:]) == UpdateWarningWords.pairedMay)
    #expect(line(wire: Self.current, paired: nil, heard: [:]) == nil)
  }

  @Test("a device that opens no Mac, only lets one in, is not warned")
  func opensNone() {
    #expect(line(wire: Self.current + 1, paired: [visitor], heard: [visitor.choiceID: Self.current]) == nil)
    #expect(line(wire: Self.current + 1, paired: [], heard: [:]) == nil)
  }

  @Test("one Mac is named alone, and two as a list in the person's language")
  func words() {
    let one = UpdateWarningWords.named(["Studio"])
    let two = UpdateWarningWords.named(["Studio", "Desk"])
    #expect(one.hasPrefix("Studio needs this update too"))
    let list = ["Studio", "Desk"].formatted(.list(type: .and))
    #expect(two.hasPrefix(list + " need this update too"))
  }

  @Test("past two Macs only the first is named and the rest counted, so the warning stays short however many there are")
  func summed() {
    let names = Array(1...30)
      .map { "Studio \($0) of the design team upstairs" }
    let many = UpdateWarningWords.named(names)
    #expect(many.hasPrefix("\(names[0]) and 29 other devices need this update too"))
    #expect(!many.contains(names[1]))
    let three = UpdateWarningWords.named(Array(names.prefix(3)))
    #expect(three.hasPrefix("\(names[0]) and 2 other devices"))
  }
}
