import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct MacDirectoryTests {
  private static let key = KeyHash(bytes: Data(repeating: 3, count: 32))
  private static let other = KeyHash(bytes: Data(repeating: 4, count: 32))

  private static func directory(
    paired: [PairedMac] = [],
    tailnet: [FoundMac] = [],
    network: [FoundMac] = [],
    answers: [String: KeyHash?] = [:]
  ) -> MacDirectory {
    var directory = MacDirectory(paired: paired, onTailnet: tailnet, onNetwork: network)
    for (address, key) in answers {
      directory.answered(address, with: key)
    }
    return directory
  }

  private static func opened(_ name: String, at address: String, key: KeyHash = key) -> PairedMac {
    PairedMac(name: name, address: address, key: key, mayConnectHere: false)
  }

  private static func routed(_ name: String, at address: String) throws -> PairedMac {
    var mac = opened(name, at: address)
    mac.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    return mac
  }

  @Test("a paired Mac a visit got into answers as sharing at its row, though the look before had no answer from it")
  func reached() {
    var directory = Self.directory(paired: [Self.opened("Studio", at: "studio.local")], answers: ["studio.local": nil])
    #expect(directory.listed.first?.sharing == false)
    directory.reached(Self.other)
    #expect(directory.listed.first?.sharing == false)
    directory.reached(Self.key)
    #expect(directory.listed.first?.sharing == true)
    #expect(directory.listed.first?.id == "studio.local")
  }

  @Test("a look begun before a visit got in can't say the Mac it reached doesn't answer; the next look's silence can")
  func reachedOutlastsTheLook() {
    var directory = Self.directory(paired: [Self.opened("Studio", at: "studio.local")])
    directory.reached(Self.key)
    directory.answered("studio.local", with: nil)
    #expect(directory.listed.first?.sharing == true)
    directory.lookBegins()
    directory.answered("studio.local", with: nil)
    #expect(directory.listed.first?.sharing == false)
  }

  @Test(
    "a visit getting in leaves another Mac's answer at its row's address said, as it may have come by another route"
  )
  func reachedKeepsAnotherKey() {
    var directory = Self.directory(paired: [Self.opened("Studio", at: "studio.local")])
    directory.answeredWithOtherKey("studio.local")
    directory.reached(Self.key)
    #expect(directory.answeredWithOtherKey(at: "studio.local"))
    var elsewhere = Self.directory(paired: [Self.opened("Studio", at: "studio.local")])
    elsewhere.answered("studio.local", with: Self.other)
    elsewhere.reached(Self.key)
    #expect(elsewhere.key(at: "studio.local") == Self.other)
  }

  @Test("a Mac a visit found nobody at is heard again only once one answers there, with its key or with another")
  func heardAgain() {
    var directory = Self.directory(paired: [Self.opened("Studio", at: "studio.local")])
    #expect(!directory.isHeard(at: "studio.local"))
    directory.answered("studio.local", with: Self.key)
    #expect(directory.isHeard(at: "studio.local"))
    directory.fellSilent("studio.local")
    #expect(!directory.isHeard(at: "studio.local"))
    directory.answered("studio.local", with: nil)
    #expect(!directory.isHeard(at: "studio.local"))
    directory.answered("studio.local", with: Self.key)
    #expect(directory.isHeard(at: "studio.local"))
    directory.fellSilent("studio.local")
    directory.answeredWithOtherKey("studio.local")
    #expect(directory.isHeard(at: "studio.local"))
  }

  @Test("a visit nobody answered leaves its Mac out of reach, not at an old answer from anywhere its dial tried")
  func silentEverywhere() throws {
    let route = "100.101.102.103"
    var directory = Self.directory(
      paired: [try Self.routed("Studio", at: "studio")],
      network: [FoundMac(name: "Studio", address: "Studio.local", online: true)],
      answers: ["Studio.local": Self.key, "studio": Self.key, route: Self.key]
    )
    #expect(directory.listed.first?.address == "Studio.local")
    directory.fellSilent("Studio.local")
    #expect(directory.listed.map(\.address) == ["studio"])
    #expect(directory.listed.first?.sharing == false)
    #expect(directory.listed.first?.online == nil)
    #expect(!directory.isHeard(at: "studio"))
    directory.answered(route, with: Self.key)
    #expect(directory.listed.first?.address == route)
    #expect(directory.isHeard(at: route))
  }

  @Test("a paired Mac nobody answered at keeps its one row, though a tailnet's list has it at an address too")
  func silentOnce() throws {
    let route = "100.101.102.103"
    var directory = Self.directory(
      paired: [try Self.routed("Studio", at: "studio.local")],
      tailnet: [FoundMac(name: "studio", address: route, online: nil)],
      answers: ["studio.local": Self.key, route: Self.key]
    )
    directory.fellSilent("studio.local")
    #expect(directory.listed.map(\.id) == ["studio.local"])
  }

  @Test(
    "a Mac kept with its name's capitals is out of reach after such a visit too, whichever way a look heard it",
    arguments: ["Studio.local", "studio.local"]
  )
  func silentHoweverWritten(heard: String) {
    var directory = Self.directory(
      paired: [Self.opened("Studio", at: "Studio.local")],
      network: [FoundMac(name: "studio", address: "studio.local", online: true)],
      answers: [heard: Self.key]
    )
    directory.fellSilent(heard)
    #expect(directory.listed.map(\.sharing) == [false])
    #expect(directory.listed.map(\.online) == [nil])
  }

  @Test("a Mac a tailnet's list shows online isn't known to be once a visit finds nobody there")
  func silentOnTailnet() {
    var directory = Self.directory(
      paired: [Self.opened("Studio", at: "studio.ts.net")],
      tailnet: [FoundMac(name: "studio", address: "studio.ts.net", online: true)],
      answers: ["studio.ts.net": Self.key]
    )
    directory.fellSilent("studio.ts.net")
    #expect(directory.listed.map(\.sharing) == [false])
    #expect(directory.listed.map(\.online) == [nil])
  }

  @Test("a Mac never paired isn't listed as sharing or online once a visit finds nobody there, its advert heard or not")
  func silentUnpaired() {
    let advert = FoundMac(name: "Office", address: "office.local", online: true)
    var directory = Self.directory(network: [advert], answers: ["office.local": Self.key])
    #expect(directory.listed.map(\.sharing) == [true])
    directory.fellSilent("office.local")
    directory.onNetwork = [advert]
    #expect(directory.listed.map(\.sharing) == [false])
    #expect(directory.listed.map(\.online) == [nil])
  }

  @Test("a Mac found and never paired keeps its row as a visit finds nobody there, until a look hears nothing either")
  func silentNearby() {
    var directory = Self.directory(
      network: [FoundMac(name: "Office", address: "office.local", online: true)],
      answers: ["office.local": Self.key]
    )
    directory.fellSilent("office.local")
    #expect(directory.listed.map(\.id) == ["office.local"])
    #expect(!directory.isHeard(at: "office.local"))
    directory.answered("office.local", with: nil)
    #expect(directory.listed.isEmpty)
  }

  @Test("paired Macs are asked first, found or at the address each was opened at, then the others found online")
  func toAsk() {
    let found = [
      FoundMac(name: "work", address: "work.ts.net", online: true),
      FoundMac(name: "studio", address: "studio.ts.net", online: true),
      FoundMac(name: "phone", address: "phone.ts.net", online: false),
    ]
    let paired = [Self.opened("studio", at: "studio.ts.net"), Self.opened("air", at: "air.local")]
    let directory = Self.directory(paired: paired, tailnet: found)
    #expect(directory.toAsk() == ["studio.ts.net", "air.local", "work.ts.net"])
  }

  @Test("a look asks only so many Macs that aren't paired, however many are left, so none holds a paired one back")
  func capped() {
    let numbers = 0..<100
    let many = numbers.map { FoundMac(name: "m\($0)", address: "m\($0).ts.net", online: true) }
    var directory = Self.directory(paired: [Self.opened("air", at: "air.local")], tailnet: many)
    let first = directory.toAsk()
    #expect(first.first == "air.local")
    #expect(first.count == MacDirectory.othersAsked + 1)
    directory.onNetwork = [FoundMac(name: "mini", address: "mini.local", online: true)]
    #expect(directory.toAsk(besides: Set(first), othersLeft: 0).isEmpty)
    #expect(directory.toAsk(besides: Set(first), othersLeft: 2) == ["m24.ts.net", "m25.ts.net"])
    #expect(directory.asksPaired("air.local"))
    #expect(!directory.asksPaired("m0.ts.net"))
  }

  @Test("the tailnet's Macs are left out until the look's own list of them came")
  func tailnetOnlyOnceHeard() {
    let listed = [FoundMac(name: "desk", address: "100.64.0.2", online: nil)]
    var directory = Self.directory(paired: [], tailnet: listed)
    directory.onNetwork = [FoundMac(name: "mini", address: "mini.local", online: true)]
    #expect(directory.toAsk(tailnetHeard: false) == ["mini.local"])
    #expect(directory.toAsk() == ["mini.local", "100.64.0.2"])
  }

  @Test("a Mac answering under its tailnet name and its local one is listed once, by the tailnet's")
  func unique() {
    let tailnet = [
      FoundMac(name: "work", address: "work.ts.net", online: true),
      FoundMac(name: "studio", address: "studio.ts.net", online: true),
    ]
    let network = [FoundMac(name: "Work-MacBook", address: "work-macbook.local", online: true)]
    let answers = ["work.ts.net": Self.key, "work-macbook.local": Self.key, "studio.ts.net": Self.other]
    let directory = Self.directory(tailnet: tailnet, network: network, answers: answers)
    #expect(directory.found.map(\.name) == ["work", "studio"])
  }

  @Test("a Mac on the tailnet and on the local network is listed once, by the tailnet")
  func merged() {
    let tailnet = [FoundMac(name: "work", address: "work.tail1234.ts.net", online: true)]
    let network = [
      FoundMac(name: "Work MacBook", address: "work.local", online: true),
      FoundMac(name: "Studio", address: "studio.local", online: true),
    ]
    let directory = Self.directory(tailnet: tailnet, network: network)
    #expect(directory.found.map(\.address) == ["work.tail1234.ts.net", "studio.local"])
  }

  @Test("a Mac paired at its local name is the one found on the tailnet, by the first label of its host name")
  func sameAcrossNames() {
    let paired = Self.opened("work", at: "work.local")
    let directory = Self.directory(paired: [paired])
    #expect(directory.same(paired, FoundMac(name: "work", address: "work.tail1234.ts.net", online: true)))
    #expect(!directory.same(paired, FoundMac(name: "studio", address: "studio.tail1234.ts.net", online: true)))
  }

  @Test("two Macs of one name that answered with different keys are two Macs; one that answered with its own is one")
  func sameNameTwoMacs() {
    let paired = Self.opened("MacBook Pro", at: "macbook-pro.ts.net")
    let tailnet = [FoundMac(name: "MacBook Pro", address: "macbook-pro.ts.net", online: true)]
    let network = [FoundMac(name: "MacBook-Pro", address: "MacBook-Pro.local", online: true)]
    let two = Self.directory(
      paired: [paired],
      tailnet: tailnet,
      network: network,
      answers: ["macbook-pro.ts.net": Self.key, "MacBook-Pro.local": Self.other]
    )
    #expect(two.found.count == 2)
    #expect(!two.same(paired, network[0]))
    let one = Self.directory(
      paired: [paired],
      tailnet: tailnet,
      network: network,
      answers: ["macbook-pro.ts.net": Self.key, "MacBook-Pro.local": Self.key]
    )
    #expect(one.found.count == 1)
    #expect(one.same(paired, network[0]))
  }

  @Test("opening an address means the paired Mac that answered there, else the one stored there, else by name")
  func openingPaired() {
    let a = Self.opened("MacBook Pro", at: "macbook-pro.local")
    let b = Self.opened("MacBook Pro", at: "macbook-pro-2.local", key: Self.other)
    let found = [FoundMac(name: "MacBook Pro", address: "macbook-pro.local", online: true)]
    let swapped = Self.directory(paired: [a, b], tailnet: found, answers: ["macbook-pro.local": Self.other])
    #expect(swapped.opening("macbook-pro.local").expecting == Self.other)
    let unanswered = Self.directory(paired: [a, b], tailnet: found)
    #expect(unanswered.opening("macbook-pro.local").expecting == Self.key)
    #expect(unanswered.opening("studio.local").expecting == nil)
  }

  @Test("opening a Mac never paired dials it by the name it was found by, expecting no key")
  func openingFound() {
    let found = [FoundMac(name: "Studio", address: "studio.local", online: true)]
    let directory = Self.directory(network: found)
    #expect(directory.opening("studio.local") == ("Studio", nil))
  }

  @Test("a paired Mac and the same Mac on the tailnet are one Mac, named as paired, opened at the tailnet's address")
  func oneListed() {
    let paired = PairedMac(name: "Work", address: "work", key: Self.key, mayConnectHere: false)
    let found = FoundMac(name: "work", address: "work.tail.ts.net", online: true)
    let directory = Self.directory(paired: [paired], tailnet: [found], answers: ["work.tail.ts.net": Self.key])
    let listed = directory.listed
    #expect(listed.map(\.name) == ["Work"])
    #expect(listed.map(\.address) == ["work.tail.ts.net"])
    #expect(listed.first?.sharing == true)
    #expect(listed.first?.otherKey == false)
  }

  @Test("paired Macs are listed whether or not they answer; any other Mac only once it answers as sharing")
  func listedWhenSharing() {
    let paired = [Self.opened("air", at: "air"), Self.opened("studio", at: "studio", key: Self.other)]
    let found = [
      FoundMac(name: "air", address: "air.ts.net", online: false),
      FoundMac(name: "studio", address: "studio.ts.net", online: true),
      FoundMac(name: "work-rex", address: "work-rex.ts.net", online: true),
      FoundMac(name: "mini", address: "mini.ts.net", online: true),
    ]
    let mini = KeyHash(bytes: Data(repeating: 9, count: 32))
    let answers: [String: KeyHash?] = ["studio.ts.net": nil, "work-rex.ts.net": nil, "mini.ts.net": mini]
    let listed = Self.directory(paired: paired, tailnet: found, answers: answers).listed
    #expect(listed.map(\.name) == ["air", "studio", "mini"])
    #expect(listed.map(\.online) == [false, true, true])
    #expect(listed.map(\.sharing) == [nil, false, true])
  }

  @Test("a paired Mac only an advert speaks for isn't known to be online once it gives no answer; one on a tailnet is")
  func advertAlone() {
    let paired = [Self.opened("Studio", at: "studio.local")]
    let advert = FoundMac(name: "Studio", address: "studio.local", online: true)
    let advertised = Self.directory(paired: paired, network: [advert], answers: ["studio.local": nil])
    #expect(advertised.listed.map(\.online) == [nil])
    let onTailnet = Self.directory(
      paired: paired,
      tailnet: [FoundMac(name: "studio", address: "studio.tail1234.ts.net", online: true)],
      network: [advert],
      answers: ["studio.local": nil, "studio.tail1234.ts.net": nil]
    )
    #expect(onTailnet.listed.map(\.online) == [true])
  }

  @Test("another Mac with a paired Mac's name, which answered with its own key, is listed as itself")
  func sameNameOtherKey() {
    let paired = Self.opened("MacBook Pro", at: "macbook-pro.ts.net")
    let stranger = FoundMac(name: "MacBook-Pro", address: "MacBook-Pro.local", online: true)
    let directory = Self.directory(paired: [paired], network: [stranger], answers: ["MacBook-Pro.local": Self.other])
    #expect(directory.listed.map(\.id) == ["macbook-pro.ts.net", "MacBook-Pro.local"])
  }

  @Test("a Mac remembered only as one that opens this one is listed as found once it answers, with its own key")
  func rememberedHereOnly() {
    let visitor = PairedMac(name: "Home", address: nil, key: Self.key, mayConnectHere: true)
    let found = FoundMac(name: "Home", address: "home.ts.net", online: true)
    let directory = Self.directory(paired: [visitor], tailnet: [found], answers: ["home.ts.net": Self.key])
    #expect(directory.listed.map(\.id) == ["home.ts.net"])
  }

  @Test("a paired Mac answering at its own address with another key keeps its row, and says so")
  func otherKey() {
    let paired = Self.opened("work", at: "work.ts.net")
    let found = FoundMac(name: "work", address: "work.ts.net", online: true)
    let directory = Self.directory(paired: [paired], tailnet: [found], answers: ["work.ts.net": Self.other])
    #expect(directory.listed.map(\.id) == ["work.ts.net"])
    #expect(directory.listed.first?.otherKey == true)
  }

  @Test("a paired Mac whose address another paired Mac now answers at is away, and no two rows share an identity")
  func addressSwapped() {
    let a = Self.opened("MacBook Pro", at: "macbook-pro.local")
    let b = Self.opened("MacBook Pro", at: "macbook-pro-2.local", key: Self.other)
    let found = [FoundMac(name: "MacBook Pro", address: "macbook-pro.local", online: true)]
    let listed = Self.directory(paired: [a, b], tailnet: found, answers: ["macbook-pro.local": Self.other]).listed
    #expect(Set(listed.map(\.id)).count == listed.count)
    #expect(listed.compactMap(\.address) == ["macbook-pro.local"])
    #expect(listed.allSatisfy { !$0.otherKey })
  }

  @Test("the Macs not paired leave out one allowed here, by the key it answered with")
  func unpaired() {
    let visitor = PairedMac(name: "Home", address: nil, key: Self.key, mayConnectHere: true)
    let found = [
      FoundMac(name: "Home", address: "home.ts.net", online: true),
      FoundMac(name: "Home", address: "home.local", online: true),
      FoundMac(name: "Studio", address: "studio.local", online: true),
    ]
    let answers: [String: KeyHash?] = [
      "home.ts.net": Self.key,
      "home.local": Self.other,
      "studio.local": KeyHash(bytes: Data(repeating: 9, count: 32)),
    ]
    let directory = Self.directory(paired: [visitor], tailnet: found, answers: answers)
    let unpaired = directory.unpaired(in: directory.listed)
    #expect(unpaired.map(\.id) == ["home.local", "studio.local"])
  }

  @Test("the Macs not paired, read from the list a draw already has, leave out those it opens and those allowed here")
  func unpairedFromTheList() {
    let work = Self.opened("Work", at: "work.local", key: KeyHash(bytes: Data(repeating: 4, count: 32)))
    let visitor = PairedMac(name: "Home", address: nil, key: Self.key, mayConnectHere: true)
    let found = [
      FoundMac(name: "Work", address: "work.local", online: true),
      FoundMac(name: "Home", address: "home.ts.net", online: true),
      FoundMac(name: "Studio", address: "studio.local", online: true),
    ]
    let answers: [String: KeyHash?] = [
      "work.local": work.key,
      "home.ts.net": Self.key,
      "studio.local": KeyHash(bytes: Data(repeating: 9, count: 32)),
    ]
    let directory = Self.directory(paired: [work, visitor], tailnet: found, answers: answers)
    let listed = directory.listed
    #expect(listed.map(\.id) == ["work.local", "home.ts.net", "studio.local"])
    let unpaired = directory.unpaired(in: listed)
    #expect(unpaired.map(\.id) == ["studio.local"])
  }

  @Test("a paired Mac off the tailnet but sharing on the local network is listed there, where it can be opened")
  func offTailnetOnNetwork() {
    let paired = Self.opened("work", at: "work.tail1234.ts.net")
    let offline = Self.directory(
      paired: [paired],
      tailnet: [FoundMac(name: "work", address: "work.tail1234.ts.net", online: false)],
      network: [FoundMac(name: "work", address: "work.local", online: true)],
      answers: ["work.local": Self.key]
    )
    #expect(offline.listed.map(\.address) == ["work.local"])
    #expect(offline.listed.first?.sharing == true)
    let silent = Self.directory(
      paired: [paired],
      tailnet: [FoundMac(name: "work", address: "work.tail1234.ts.net", online: true)],
      network: [FoundMac(name: "work", address: "work.local", online: true)],
      answers: ["work.tail1234.ts.net": nil, "work.local": Self.key]
    )
    #expect(silent.listed.map(\.address) == ["work.local"])
  }

  @Test("while the tailnet's address hasn't answered yet, the tailnet still lists the Mac")
  func tailnetFirst() {
    let directory = Self.directory(
      tailnet: [FoundMac(name: "work", address: "work.tail1234.ts.net", online: true)],
      network: [FoundMac(name: "work", address: "work.local", online: true)],
      answers: ["work.local": Self.key]
    )
    #expect(directory.found.map(\.address) == ["work.tail1234.ts.net"])
  }

  @Test("answers from addresses the last look didn't ask are forgotten, so no old Sharing stays")
  func forgetsAnswers() {
    var directory = Self.directory(answers: ["a.local": Self.key, "b.local": Self.other])
    directory.forgetAnswers(besides: ["a.local"])
    #expect(directory.isSharing("a.local") == true)
    #expect(directory.isSharing("b.local") == nil)
  }

  @Test("a paired Mac nothing found is asked at its route")
  func askedAtRoute() throws {
    let directory = Self.directory(paired: [try Self.routed("air", at: "air.local")])
    #expect(directory.toAsk() == ["air.local", "100.101.102.103"])
  }

  @Test("a list naming a paired Mac never stands for it: the paired Mac is still asked where opened and at its route")
  func nameOnListNotPaired() throws {
    let directory = Self.directory(
      paired: [try Self.routed("studio", at: "studio.local")],
      tailnet: [FoundMac(name: "studio", address: "studio.ts.net", online: true)]
    )
    #expect(directory.toAsk() == ["studio.local", "100.101.102.103", "studio.ts.net"])
    #expect(!directory.asksPaired("studio.ts.net"))
    #expect(directory.toAsk(othersLeft: 0) == ["studio.local", "100.101.102.103"])
  }

  @Test("a list's Mac at a paired Mac's own route, or one heard nearby by its name, is the paired Mac's to ask")
  func ownRouteOrNearby() throws {
    let directory = Self.directory(
      paired: [try Self.routed("studio", at: "studio.lan")],
      tailnet: [FoundMac(name: "studio", address: "100.101.102.103", online: true)],
      network: [FoundMac(name: "studio", address: "studio.local", online: true)]
    )
    #expect(directory.toAsk(othersLeft: 0) == ["100.101.102.103", "studio.local", "studio.lan"])
  }

  @Test("a paired Mac that answers only at its route is listed there")
  func listedAtRoute() throws {
    let directory = Self.directory(
      paired: [try Self.routed("air", at: "air.local")],
      answers: ["air.local": nil, "100.101.102.103": Self.key]
    )
    #expect(directory.listed.map(\.address) == ["100.101.102.103"])
    #expect(directory.listed.first?.sharing == true)
  }

  @Test("opening an address written another way than where a Mac was paired expects that Mac's key")
  func openingWrittenOtherwise() {
    let paired = Self.opened("Studio", at: "fd7a:115c:a1e0::4")
    let directory = Self.directory(paired: [paired])
    #expect(directory.opening("fd7a:115c:a1e0:0:0:0:0:4") == ("Studio", Self.key))
  }

  @Test("a paired Mac that answers with its key only at its route is online, whatever a stale list says")
  func onlineAtRoute() throws {
    let directory = Self.directory(
      paired: [try Self.routed("studio", at: "studio.local")],
      tailnet: [FoundMac(name: "studio", address: "studio.tail1234.ts.net", online: false)],
      answers: ["studio.local": nil, "100.101.102.103": Self.key]
    )
    let listed = try #require(directory.listed.first)
    #expect(listed.address == "100.101.102.103")
    #expect(listed.online == true)
  }
}
