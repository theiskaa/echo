import CryptoKit
import EchoFront
import EchoLink
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileSettingsPresenterTests {
  @Test("Forget asks with the pair-again line")
  func forgetAsks() throws {
    let key = KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: key, mayConnectHere: false)
    let state = MobileSettingsPresenter.state(name: nil, paired: [studio], looks: MacLooks(), forgetFailed: nil)
    let row = try #require(state.macs.macs.first)
    #expect(row.forgetQuestion == "Forget Studio?")
    #expect(row.forgetDetail == "To open it again, pair again while you're near it. On Studio, forget this iPad too.")
    #expect(row.forgetEvent == .forgetOpened(row.id))
    #expect(state.name.placeholder == "iPad")
  }
}
