import EchoWire

/// The Macs one look knows of, and which of them are one Mac: the paired Macs, the Macs found on the tailnet and on
/// the local network, and what each address answered when asked whether it is sharing. Once an address has answered,
/// its key says which Mac it is, so another Mac of the same name is never taken for a paired one; until then its name
/// does.
public struct MacDirectory: Equatable, Sendable {
  /// Macs not paired that one look asks: more than a person has, few enough to answer in seconds.
  public static let othersAsked = 24

  /// The paired Macs.
  public var paired: [PairedMac]
  /// The Macs on the tailnet, from the last look.
  public var onTailnet: [FoundMac]
  /// The Macs on the local network, from the last look.
  public var onNetwork: [FoundMac]
  // What each address asked answered: its key when it is sharing, nil when it isn't.
  private var answers: [String: KeyHash?] = [:]
  // The addresses asked that answered, as a paired Mac's route, with another key than the one expected there.
  private var otherKeys: Set<String> = []
  // The addresses a visit got in at since the last look began, which no silence from that look can take back.
  private var reachedNow: Set<String> = []
  // The addresses a visit found nobody at that no look has asked since; never a paired Mac's, which keeps its row.
  private(set) var silent: Set<String> = []

  /// Creates a directory.
  ///
  /// - Parameters:
  ///   - paired: The paired Macs.
  ///   - onTailnet: The Macs on the tailnet.
  ///   - onNetwork: The Macs on the local network.
  public init(paired: [PairedMac] = [], onTailnet: [FoundMac] = [], onNetwork: [FoundMac] = []) {
    self.paired = paired
    self.onTailnet = onTailnet
    self.onNetwork = onNetwork
  }

  /// Notes what an address answered.
  ///
  /// - Parameters:
  ///   - address: The address asked.
  ///   - key: The key it answered with when it is sharing; nil when it isn't.
  public mutating func answered(_ address: String, with key: KeyHash?) {
    // A look begun before the visit got in may have asked while the Mac dozed: its silence says nothing now.
    guard key != nil || !reachedNow.contains(address) else {
      return
    }
    answers[address] = .some(key)
    otherKeys.remove(address)
    silent.remove(address)
  }

  /// Notes that an address answered with another key than the paired Mac's whose route it is: it isn't sharing as
  /// that Mac, and its row says the key changed.
  ///
  /// - Parameter address: The address asked.
  public mutating func answeredWithOtherKey(_ address: String) {
    answers[address] = .some(nil)
    otherKeys.insert(address)
    silent.remove(address)
  }

  /// Notes that a visit found nobody at an address, nor where else a dial tries the paired Mac listed there: each reads
  /// as asked with no answer, whatever a look heard of it before. A Mac found at one stays found, as a name typed goes
  /// where it was heard (``address(typed:hasTunnel:)``), but is no longer known to be online, whatever its list said.
  ///
  /// - Parameter address: The address the Mac is listed at.
  public mutating func fellSilent(_ address: String) {
    let mac = pairedMac(at: address)
    let dialled = ReachOrder.addresses(asked: address, kept: mac?.address, routes: mac?.routes ?? [])
    for index in onNetwork.indices where Self.has(dialled, onNetwork[index].address) {
      onNetwork[index].online = nil
    }
    for index in onTailnet.indices where Self.has(dialled, onTailnet[index].address) {
      onTailnet[index].online = nil
    }
    // However each is written: a Mac paired by scanning is kept with its name's capitals, and found without them.
    let written = dialled + [mac?.address].compactMap(\.self) + onNetwork.map(\.address)
    for address in written where Self.has(dialled, address) {
      answers[address] = .some(nil)
      otherKeys.remove(address)
      if mac?.address == nil {
        silent.insert(address)
      }
    }
  }

  /// Whether a Mac answered at `address`, with whichever key, as last known.
  ///
  /// - Parameter address: The address the Mac is listed at.
  /// - Returns: Whether it is there, as far as is known.
  public func isHeard(at address: String) -> Bool {
    isSharing(address) == true || otherKeys.contains(address)
  }

  /// Notes that the paired Mac with `key` answered as sharing where its row shows it, as a visit got in there: what a
  /// look before heard, such as no answer while it dozed, says no more, nor does silence from the look under way. Its
  /// row stays where it was. Another Mac answering at that address still says so: the visit may have got in by
  /// another route.
  ///
  /// - Parameter key: The paired Mac's key.
  public mutating func reached(_ key: KeyHash) {
    guard let shown = listed.first(where: { $0.pairedKey == key })?.address, !otherKeys.contains(shown) else {
      return
    }
    let answer = self.key(at: shown)
    guard answer == nil || answer == key else {
      return
    }
    answered(shown, with: key)
    reachedNow.insert(shown)
  }

  /// Forgets what addresses not asked in the last look answered, so a Mac beyond those asked doesn't keep an old
  /// answer.
  ///
  /// - Parameter asked: The addresses asked in the last look.
  public mutating func forgetAnswers(besides asked: Set<String>) {
    answers = answers.filter { asked.contains($0.key) }
    otherKeys.formIntersection(asked)
    silent.formIntersection(asked)
  }

  /// Notes that a look begins: everything it hears comes after any visit got in, so its silence counts.
  public mutating func lookBegins() {
    reachedNow.removeAll()
  }

  /// Whether the Mac at `address` answered as sharing.
  ///
  /// - Returns: Whether it is sharing; nil until it has been asked.
  public func isSharing(_ address: String) -> Bool? {
    answers[address].map { $0 != nil }
  }

  /// The key the Mac at `address` answered with.
  ///
  /// - Returns: The key; nil until it answered as sharing.
  public func key(at address: String) -> KeyHash? {
    answers[address] ?? nil
  }

  /// Whether the Mac at `address` answered with another key than the one expected there.
  ///
  /// - Returns: Whether it did, in the last look.
  public func answeredWithOtherKey(at address: String) -> Bool {
    otherKeys.contains(address)
  }

  /// The Macs found, each once. The same Mac on both lists, as "work.tail1234.ts.net" and "work.local", is
  /// listed once, by the tailnet, which reaches it anywhere, unless the tailnet can't reach it now (offline there, not
  /// known to be online there and not answering as sharing, or not answering as sharing while its local address does):
  /// then by the local network, where it is. Two that share a name but answered with different keys are two Macs; two
  /// addresses that answered with one key are one Mac, listed by the first.
  public var found: [FoundMac] {
    var hosts: [String: String] = [:]
    return found(hosts: &hosts)
  }

  // ``found``, with the hosts parsed so far, which a listing goes on with.
  func found(hosts: inout [String: String]) -> [FoundMac] {
    var shadowed: Set<String> = []
    let network = onNetwork.filter { mac in
      for known in onTailnet
      where Self.host(known.address, parsed: &hosts) == Self.host(mac.address, parsed: &hosts) {
        if let one = key(at: known.address), let other = key(at: mac.address), one != other {
          continue
        }
        let reaches = known.online == true || isSharing(known.address) == true
        let unreachable = !reaches || (isSharing(known.address) == false && isSharing(mac.address) == true)
        guard unreachable else {
          return false
        }
        shadowed.insert(known.address)
      }
      return true
    }
    let both = onTailnet.filter { !shadowed.contains($0.address) } + network
    var seen: Set<KeyHash> = []
    return both.filter { mac in
      guard let key = key(at: mac.address) else {
        return true
      }
      return seen.insert(key).inserted
    }
  }

  /// The address to ask next whether it is sharing, besides those already asked: the paired Macs first, found on this
  /// network by name or anywhere at one of their own routes, and always where each was opened and at its route, then
  /// the other Macs found and not offline, while `othersLeft` of them may still be asked, so a large tailnet or a busy
  /// network never holds a paired Mac back or sends this Mac's certificate to everything on it. A name on a tailnet's
  /// list alone never makes a Mac a paired one, so a list can't spend asks that aren't counted. Of the others, those
  /// known to be online come first, the tailnet's then the local network's, and those only kept from a list last, so a
  /// list gone stale never crowds out a Mac heard now. Every address is asked, also one that shares another's name, so
  /// two Macs of one name are told apart.
  ///
  /// - Parameters:
  ///   - asked: Addresses already asked.
  ///   - othersLeft: How many more Macs that aren't paired may be asked.
  ///   - tailnetHeard: Whether the tailnet's list may be asked; when not, its Macs are left out as if none were found.
  ///   - networkHeard: Whether this network's browse may be asked; when not, its Macs, as a network left may have
  ///     given them, are left out as if none were found.
  /// - Returns: The address, or nil when nothing is left to ask.
  public func nextAddress(
    besides asked: Set<String> = [],
    othersLeft: Int = othersAsked,
    tailnetHeard: Bool = true,
    networkHeard: Bool = true
  ) -> String? {
    let (mine, others) = candidates(tailnetHeard: tailnetHeard, networkHeard: networkHeard)
    let fresh = { (address: String) in !asked.contains { TailnetRoute.isSame($0, address) } }
    let other = othersLeft > 0 ? others.first(where: fresh) : nil
    return mine.first(where: fresh) ?? other
  }

  /// Asking `address`, and whether it spends an ask, as ``asksPaired(_:)`` says: told only once it is asked, so an
  /// address waiting for a place to be asked from builds no list of the paired Macs' addresses more.
  ///
  /// - Parameter address: The address asked.
  /// - Returns: The ask.
  public func ask(_ address: String) -> MacAsk {
    MacAsk(address: address, spends: !asksPaired(address))
  }

  // What a look may ask, each once, in order: the paired Macs' addresses, then the other Macs found and not offline,
  // those known to be online before those only kept from a list, and this network's few before the tailnet's, which may
  // be full of servers.
  private func candidates(tailnetHeard: Bool, networkHeard: Bool) -> (paired: [String], others: [String]) {
    let network = networkHeard ? onNetwork : []
    let tailnet = tailnetHeard ? onTailnet : []
    let mine = pairedAsks(in: tailnet + network, network: network)
    let listed = network + tailnet
    let present = listed.filter { $0.online != false && !Self.has(mine, $0.address) }
    let others = present.filter { $0.online == true } + present.filter { $0.online == nil }
    var asking = mine
    for mac in others where !Self.has(asking, mac.address) {
      asking.append(mac.address)
    }
    return (mine, Array(asking.dropFirst(mine.count)))
  }

  /// Whether asking `address` asks a paired Mac: one found on this network by its name, or at one of its routes, where
  /// it was opened, or its route, as every list kept writes them, heard in the look under way or not. Those aren't
  /// counted against the Macs that aren't paired. An address is told however it is written, so a route a list kept
  /// writes short, as "fd7a:115c:a1e0::4", is the paired Mac's written whole too, as a look that hasn't heard that list
  /// asks it.
  ///
  /// - Parameter address: An address to ask.
  /// - Returns: Whether it is a paired Mac's.
  func asksPaired(_ address: String) -> Bool {
    let asks = pairedAsks(in: onTailnet + onNetwork, network: onNetwork)
    return Self.has(asks, address)
  }

  // The paired Macs' addresses to ask, in order: each found on this network by its name or anywhere at one of its own
  // routes, then where each was opened and its route.
  private func pairedAsks(in everyFound: [FoundMac], network: [FoundMac]) -> [String] {
    #if DEBUG
      PairedAsksBuilt.counting?.add()
    #endif
    var asking: [String] = []
    var hosts: [String: String] = [:]
    func add(_ address: String) {
      guard !address.isEmpty, !Self.has(asking, address) else {
        return
      }
      asking.append(address)
    }
    let present = everyFound.filter { $0.online != false }
    for found in present {
      let isMine = paired.contains { mac in
        let atRoute = mac.routes.contains { $0.matches(found.address) }
        let nearby = Self.sameByName(mac, found, hosts: &hosts) && network.contains { $0.address == found.address }
        return atRoute || nearby
      }
      if isMine {
        add(found.address)
      }
    }
    for mac in paired {
      guard let address = mac.address else {
        continue
      }
      add(address)
      if let route = ReachOrder.route(mac.routes) {
        add(route)
      }
    }
    return asking
  }

  // Whether `addresses` has `address`, however either is written.
  private static func has(_ addresses: [String], _ address: String) -> Bool {
    addresses.contains { TailnetRoute.isSame($0, address) }
  }

  /// The key to expect at `address`: the paired Mac's whose route it is, any of its routes however written, so a
  /// stranger at a route gone stale is no answer and never sees this Mac's certificate; nil for any other address.
  ///
  /// - Parameter address: The address asked.
  /// - Returns: The paired Mac's key, or nil.
  public func expecting(at address: String) -> KeyHash? {
    paired.first { mac in mac.routes.contains { $0.matches(address) } }?
      .key
  }

  /// What opening `address` dials: the paired Mac's name and key when it is one, so the dial refuses any other key;
  /// else the name it was found by.
  ///
  /// - Parameter address: The address being opened.
  /// - Returns: The name to show, and the key to expect.
  public func opening(_ address: String) -> (name: String, expecting: KeyHash?) {
    let mac = pairedMac(at: address)
    let seen = found.first { $0.address == address }
    return (mac?.name ?? seen?.name ?? address, mac?.key)
  }

  /// The paired Mac that opening `address` means: the one whose key the address answered with, else the one stored
  /// at it, however it is written, as for a Mac whose key changed, so its dial explains; else the one found there by
  /// name.
  ///
  /// - Parameter address: The address being opened.
  /// - Returns: The paired Mac, or nil for one never paired.
  private func pairedMac(at address: String) -> PairedMac? {
    if let answered = key(at: address), let mac = paired.first(where: { $0.key == answered }) {
      return mac
    }
    if let mac = paired.first(where: { $0.address.map { TailnetRoute.isSame($0, address) } == true }) {
      return mac
    }
    let seen = found.first { $0.address == address }
    return seen.flatMap { seen in paired.first { same($0, seen) } }
  }

  /// Whether `paired` is `found`: by the key `found` answered with, once it has, so another Mac of the same name is
  /// never taken for it; until then by name.
  ///
  /// - Parameters:
  ///   - paired: A paired Mac.
  ///   - found: A Mac found.
  /// - Returns: Whether they are one Mac.
  public func same(_ paired: PairedMac, _ found: FoundMac) -> Bool {
    var hosts: [String: String] = [:]
    return same(paired, found, hosts: &hosts)
  }

  // ``same(_:_:)``, with the hosts parsed so far.
  func same(_ paired: PairedMac, _ found: FoundMac, hosts: inout [String: String]) -> Bool {
    if let answered = key(at: found.address) {
      return answered == paired.key
    }
    return Self.sameByName(paired, found, hosts: &hosts)
  }

  // By the host's first label, so a Mac paired at "work.local" is the one found as "work.tail1234.ts.net".
  private static func sameByName(_ paired: PairedMac, _ found: FoundMac, hosts: inout [String: String]) -> Bool {
    guard let address = paired.address else {
      return false
    }
    return address == found.name || host(address, parsed: &hosts) == host(found.address, parsed: &hosts)
  }

  // ``host(_:)``, parsed once for each address: a listing compares each with many others, and a parse takes 0.5 to
  // 1.5 µs on an M5 Pro.
  private static func host(_ address: String, parsed: inout [String: String]) -> String {
    if let host = parsed[address] {
      return host
    }
    let host = host(address)
    parsed[address] = host
    return host
  }

  // A host name's first label, lowercased: "Work.local" and "work.tail1234.ts.net" are both "work". An address, as
  // "100.64.0.1" or "fd7a:115c:a1e0::1", is whole, so no two addresses are taken for one Mac by their first part.
  static func host(_ address: String) -> String {
    if TailnetRoute.bytes(of: address) != nil {
      return address.lowercased()
    }
    let labels = address.split(separator: ".")
    let label = labels.first.map(String.init) ?? address
    return label.lowercased()
  }
}
