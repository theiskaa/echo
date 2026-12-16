import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("what a device says it is comes with its request, is remembered with it, and is said while it is in")
  func deviceSaid() async throws {
    let (service, store, _, states) = try make()
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = Self.enter(viewer, as: "Studio", device: .iPad, knowsMac: false)
    let code = try await waitForRequest(states)
    #expect(states.last?.request?.device == .iPad)
    await service.decide(true, id: code, control: false, remember: true)
    #expect(try await entered == "work")
    #expect(await store.mac(with: viewerKey)?.device == .iPad)
    await eventually { states.last?.viewer != nil }
    #expect(states.last?.viewerDevice == .iPad)
    close()
    await served
    await eventually { states.last?.viewer == nil }
    #expect(states.last?.viewerDevice == nil)
  }

  @Test("a device remembered before devices said what they are is kept as what it says the next time it comes in")
  func deviceHeardLater() async throws {
    let (service, store, _, states) = try make()
    let old = PairedMac(name: "Studio", address: nil, key: viewerKey, mayConnectHere: true)
    try await store.remember(old)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    #expect(try await Self.enter(viewer, as: "Studio", device: .iPhone) == "work")
    await eventually { states.last?.viewer != nil }
    #expect(await store.mac(with: viewerKey)?.device == .iPhone)
    #expect(states.last?.viewerDevice == .iPhone)
    close()
    await served
  }
}
