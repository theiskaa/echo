import EchoTestSupport
import EchoWire
import Foundation
import Security
import Testing

@testable import EchoLink

struct PairedMacsTests {
  private let seal = TestSeal.make()
  private let work = PairedMac.sample("work", keyByte: 1, mayConnectHere: false)

  @Test("a scanned invite would take the place of a Mac of another key opened at its host, whatever the case, or route")
  func otherAtInvite() throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    let invite = Invite.sample(for: KeyHash.sample("scanned"), host: "studio.local", route: route)
    let key = KeyHash.sample("paired")
    for address in ["studio.local", "Studio.local", "100.101.102.103"] {
      let paired = PairedMac(name: "Studio", address: address, key: key, mayConnectHere: false)
      let macs = PairedMacs([paired])
      #expect(macs.other(at: invite) == paired)
    }
    let elsewhere = PairedMac(name: "Studio", address: "desk.local", key: key, mayConnectHere: false)
    let connectsHere = PairedMac(name: "Studio", address: nil, key: key, mayConnectHere: true)
    let same = PairedMac(name: "Studio", address: "studio.local", key: invite.keyHash, mayConnectHere: false)
    let others = PairedMacs([elsewhere, connectsHere, same])
    #expect(others.other(at: invite) == nil)
  }

  @Test("pairing a Mac again under a new name replaces it, so one key is one Mac")
  func oneMacPerKey() {
    var macs = PairedMacs([work])
    var renamed = work
    renamed.name = "Work Mac"
    macs.remember(renamed)
    #expect(macs.macs == [renamed])
  }

  @Test(
    "a Mac renamed there, or come back as another kind of device, keeps everything else, and one no longer paired pairs nothing"
  )
  func renamed() {
    var macs = PairedMacs([work])
    macs.heard(work.key, Hello(name: "Desk", device: .iPad))
    #expect(macs.macs.map(\.name) == ["Desk"])
    #expect(macs.macs.first?.device == .iPad)
    #expect(macs.macs.first?.address == work.address)
    var none = PairedMacs()
    none.heard(work.key, Hello(name: "Desk", device: .mac))
    #expect(none.macs.isEmpty)
  }

  @Test("pairing again from the other side keeps the kind of device a Mac said it is, and a newer one replaces it")
  func keepsDevice() {
    var macs = PairedMacs([PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true, device: .iPad)])
    macs.remember(PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: false))
    #expect(macs.macs.first?.device == .iPad)
    macs.remember(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true, device: .iPhone))
    #expect(macs.macs.first?.device == .iPhone)
  }

  @Test("a Mac saved before devices said their kind, or of a kind a later version added, is read with no kind")
  func savedWithoutDevice() throws {
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let saved = try encoder.encode(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true))
    #expect(try decoder.decode(PairedMac.self, from: saved).device == nil)
    var object = try #require(try JSONSerialization.jsonObject(with: saved) as? [String: Any])
    object["device"] = 9
    let later = try JSONSerialization.data(withJSONObject: object)
    #expect(try decoder.decode(PairedMac.self, from: later).device == nil)
    object["device"] = 3
    let iPad = try JSONSerialization.data(withJSONObject: object)
    #expect(try decoder.decode(PairedMac.self, from: iPad).device == .iPad)
  }

  @Test("pairing the other way keeps what was known: the address this Mac reaches it at, and leave to connect here")
  func keepsWhatWasKnown() {
    var macs = PairedMacs([work])
    macs.remember(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true))
    macs.remember(PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: false))
    #expect(macs.macs.first?.address == "work")
    #expect(macs.macs.first?.mayConnectHere == true)
  }

  @Test("opening a Mac that may only watch this one doesn't give it leave to control")
  func openingKeepsWatchOnly() {
    var macs = PairedMacs([
      PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true, mayControl: false)
    ])
    macs.remember(PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: false, mayControl: true))
    #expect(macs.macs.first?.mayControl == false)
  }

  @Test("a list saved before leave to control existed reads as allowed to control")
  func olderListMayControl() throws {
    let saved = PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true, mayControl: false)
    let encoder = JSONEncoder()
    let encoded = try encoder.encode(saved)
    var fields = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    fields["mayControl"] = nil
    let older = try JSONSerialization.data(withJSONObject: fields)
    let decoder = JSONDecoder()
    let read = try decoder.decode(PairedMac.self, from: older)
    #expect(read.mayControl)
  }

  @Test("a list saved before sound reads as not yet answered, which no device hears by")
  func olderListSound() throws {
    var saved = PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true)
    saved.mayHear = true
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let encoded = try encoder.encode(saved)
    #expect(try decoder.decode(PairedMac.self, from: encoded).mayHear == true)
    var fields = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    fields["mayHear"] = nil
    let older = try JSONSerialization.data(withJSONObject: fields)
    #expect(try decoder.decode(PairedMac.self, from: older).mayHear == nil)
  }

  @Test("the answer on sound is kept when the Mac pairs again or is opened, and Forget takes it with leave to connect")
  func soundKept() {
    let both = PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: true)
    var macs = PairedMacs([both])
    macs.letHear(work.key, true)
    macs.remember(PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: false))
    macs.remember(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true))
    #expect(macs.macs.first?.mayHear == true)
    macs.letHear(work.key, false)
    #expect(macs.macs.first?.mayHear == false)
    macs.stopAllowing(work.key)
    #expect(macs.macs.first?.mayHear == nil)
    macs.letHear(work.key, true)
    #expect(macs.macs.first?.mayHear == nil)
  }

  @Test("a Mac saved before unlocking may not unlock this one, whatever else it may do")
  func unlockOffWhenMissing() throws {
    var saved = PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true)
    saved.mayUnlock = true
    let encoder = JSONEncoder()
    let encoded = try encoder.encode(saved)
    var fields = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    fields["mayUnlock"] = nil
    let older = try JSONSerialization.data(withJSONObject: fields)
    let decoder = JSONDecoder()
    let read = try decoder.decode(PairedMac.self, from: older)
    #expect(read.mayControl)
    #expect(!read.mayUnlock)
  }

  @Test("only a Mac that may control this one may unlock it, and Forget or a pairing again without control ends it")
  func unlockFollowsControl() {
    var macs = PairedMacs([
      PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true),
      PairedMac(name: "home", address: nil, key: KeyHash.sample("home"), mayConnectHere: true, mayControl: false),
    ])
    macs.letUnlock(work.key, true)
    macs.letUnlock(KeyHash.sample("home"), true)
    #expect(macs.mac(with: work.key)?.mayUnlock == true)
    #expect(macs.mac(with: KeyHash.sample("home"))?.mayUnlock == false)
    macs.remember(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true, mayControl: false))
    #expect(macs.mac(with: work.key)?.mayUnlock == false)
    macs.remember(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true))
    macs.letUnlock(work.key, true)
    macs.stopAllowing(work.key)
    macs.remember(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true))
    #expect(macs.mac(with: work.key)?.mayUnlock == false)
  }

  @Test("control taken from a device takes its unlocking along, and giving it back brings none")
  func unlockGoesWithControl() {
    var macs = PairedMacs([PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true)])
    macs.letUnlock(work.key, true)
    macs.letControl(work.key, false)
    macs.letControl(work.key, true)
    #expect(macs.mac(with: work.key)?.mayControl == true)
    #expect(macs.mac(with: work.key)?.mayUnlock == false)
  }

  @Test("a device no longer let in keeps no permission, and none can be given to it")
  func removedKeepsNothing() {
    var macs = PairedMacs([PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: true)])
    macs.letHear(work.key, true)
    macs.letUnlock(work.key, true)
    macs.stopAllowing(work.key)
    macs.letControl(work.key, true)
    macs.letHear(work.key, true)
    macs.letUnlock(work.key, true)
    let left = macs.mac(with: work.key)
    #expect(left?.mayControl == false)
    #expect(left?.mayHear == nil)
    #expect(left?.mayUnlock == false)
  }

  @Test("an approval here gives Unlock as just chosen, and a Mac that only connected there keeps what it had here")
  func unlockAsApproved() {
    var macs = PairedMacs([PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true)])
    macs.letUnlock(work.key, true)
    macs.remember(PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: false))
    #expect(macs.mac(with: work.key)?.mayUnlock == true)
    macs.remember(PairedMac(name: "work", address: nil, key: work.key, mayConnectHere: true))
    #expect(macs.mac(with: work.key)?.mayUnlock == false)
  }

  @Test("a device first remembered with unlock but only to watch may not unlock this Mac")
  func newWatcherNeverUnlocks() {
    var watcher = PairedMac(name: "home", address: nil, key: KeyHash.sample("home"), mayConnectHere: true)
    watcher.mayControl = false
    watcher.mayUnlock = true
    var opened = PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: false)
    opened.mayUnlock = true
    var macs = PairedMacs()
    macs.remember(watcher)
    macs.remember(opened)
    #expect(macs.mac(with: KeyHash.sample("home"))?.mayUnlock == false)
    #expect(macs.mac(with: work.key)?.mayUnlock == false)
  }

  @Test("a Mac remembered again keeps the routes it said, and the routes it says next take their place")
  func routes() throws {
    let route = try #require(TailnetRoute(.name, bytes: Array("work.example.ts.net".utf8)))
    var macs = PairedMacs([work])
    macs.keepRoutes([route], for: work.key)
    macs.remember(PairedMac(name: "work", address: "work", key: work.key, mayConnectHere: false))
    #expect(macs.macs.first?.routes == [route])
    macs.keepRoutes([], for: work.key)
    #expect(macs.macs.first?.routes == [])
  }

  @Test("a list saved before routes reads with none, as does one whose routes can't be read")
  func olderListRoutes() throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    var saved = work
    saved.routes = [route]
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let encoded = try encoder.encode(saved)
    #expect(try decoder.decode(PairedMac.self, from: encoded).routes == [route])
    var fields = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    for routes: Any? in [nil, [["kind": 2, "bytes": [192, 168, 0, 1]]]] {
      fields["routes"] = routes
      let older = try JSONSerialization.data(withJSONObject: fields)
      let read = try decoder.decode(PairedMac.self, from: older)
      #expect(read.routes.isEmpty)
      #expect(read.key == work.key)
    }
  }

  @Test("while the Keychain can't say the newest serial, nothing is saved, so no older serial is written over it")
  func unknownSerial() throws {
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
    let unreadable = try #require(Seal(privateKey: key, counter: SealCounter(read: { nil }, write: { _ in })))
    let keeping = ListKeeping.unsaved()
    #expect(throws: LinkError.pairedMacsUnsaved) {
      try PairedMacs([work])
        .save(to: keeping, seal: unreadable, after: unreadable.latest ?? 0)
    }
    #expect(keeping.read() == .absent)
  }

  @Test("forgetting one direction of a two-way pair keeps the other; a Mac with nothing left goes")
  func oneDirection() {
    let key = KeyHash(bytes: Data(repeating: 7, count: 32))
    var list = PairedMacs([PairedMac(name: "work", address: "work.ts.net", key: key, mayConnectHere: true)])
    list.stopAllowing(key)
    #expect(list.macs.first?.address == "work.ts.net")
    #expect(list.macs.first?.mayConnectHere == false)
    list.stopOpening(key)
    #expect(list.macs.isEmpty)
    var visitor = PairedMacs([PairedMac(name: "Home", address: "home.ts.net", key: key, mayConnectHere: true)])
    visitor.stopOpening(key)
    #expect(visitor.macs.first?.address == nil)
    #expect(visitor.macs.first?.mayConnectHere == true)
  }

  @Test("an address belongs to one Mac: remembering another there takes it from the first")
  func oneMacPerAddress() {
    let first = KeyHash(bytes: Data(repeating: 7, count: 32))
    let second = KeyHash(bytes: Data(repeating: 8, count: 32))
    var list = PairedMacs([
      PairedMac(name: "old", address: "work.local", key: first, mayConnectHere: true)
    ])
    list.remember(PairedMac(name: "new", address: "work.local", key: second, mayConnectHere: false))
    #expect(list.macs.first { $0.key == first }?.address == nil)
    #expect(list.macs.first { $0.key == first }?.mayConnectHere == true)
    #expect(list.macs.first { $0.key == second }?.address == "work.local")
  }

  @Test("an address belongs to one Mac however it is written: an IPv6 address written whole is the one written short")
  func oneMacPerAddressWritten() {
    let first = KeyHash(bytes: Data(repeating: 7, count: 32))
    let second = KeyHash(bytes: Data(repeating: 8, count: 32))
    var list = PairedMacs([
      PairedMac(name: "old", address: "fd7a:115c:a1e0::4", key: first, mayConnectHere: false)
    ])
    list.remember(PairedMac(name: "new", address: "fd7a:115c:a1e0:0:0:0:0:4", key: second, mayConnectHere: false))
    #expect(list.macs.map(\.key) == [second])
  }
}
