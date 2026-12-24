import EchoLink

extension ListedMac {
  static func sharing(_ name: String, at address: String, key: KeyHash? = nil) -> ListedMac {
    ListedMac(id: address, name: name, address: address, online: true, sharing: true, otherKey: false, pairedKey: key)
  }
}
