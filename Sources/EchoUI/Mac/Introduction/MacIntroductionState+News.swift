extension MacIntroductionState {
  /// Whether a Mac is being paired over the page.
  var isPairing: Bool {
    if case .pairing = body {
      return true
    }
    return false
  }

  /// The Macs listed on the page, from the top.
  var rows: [String] {
    if case .devices(let devices) = body {
      return devices.macs.map(\.id)
    }
    return []
  }

  /// Whether its problem stands over the middle: on the last page, whose lists can leave no room in sight under them.
  var problemLeads: Bool {
    if case .devices = body {
      return true
    }
    return false
  }

  /// What stands on the page that VoiceOver says once it comes, line by line: a permission that is on or asked for, and
  /// each device with where it stands.
  var news: [String] {
    switch body {
    case .nothing, .uses, .pairing:
      []
    case .permissions(let permissions):
      permissions.compactMap { permission in
        switch permission.standing {
        case .on(let allowed): "\(permission.title), \(allowed)"
        case .asked: "\(permission.title), \(permission.detail)"
        case .present, .next, .passed: nil
        }
      }
    case .devices(let devices):
      devices.macs.map { "\($0.mac.name), \($0.end == .paired ? devices.paired : $0.mac.detail)" }
        + [devices.phone?.joined].compactMap(\.self)
    }
  }
}
