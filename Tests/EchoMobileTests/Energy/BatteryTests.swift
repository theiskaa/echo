import Foundation
import Testing

@testable import EchoMobile

struct BatteryTests {
  @Test("the device is on power while it charges or is full on its charger, and not while its state isn't known")
  func onPower() {
    #expect(Battery(state: .charging, level: 0.4).onPower)
    #expect(Battery(state: .full, level: 1).onPower)
    #expect(!Battery(state: .unplugged, level: 0.4).onPower)
    #expect(!Battery(state: .unknown, level: -1).onPower)
  }

  @Test("the log's line says the level in whole percent and the state, and the state alone while no level is known")
  func line() {
    let level = 0.72.formatted(.percent.precision(.fractionLength(0)))
    #expect(Battery(state: .charging, level: 0.716).line == "\(level), charging")
    #expect(Battery(state: .unknown, level: -1).line == "state unknown")
  }
}
