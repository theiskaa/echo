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

  /// What stands on the page that VoiceOver says once it comes, line by line: a permission that is on or still off, and
  /// each device with where it stands.
  var news: [String] {
    switch body {
    case .nothing, .uses, .pairing:
      []
    case .permissions(let rows, _, _, _):
      rows.compactMap { row in
        switch row.status {
        case .on(let on): "\(row.title), \(on)"
        case .reopening(let reopening): "\(row.title), \(reopening)"
        case .allow, .reopen: row.isWarning ? "\(row.title), \(row.detail)" : nil
        }
      }
    case .devices(let devices):
      devices.macs.map { "\($0.mac.name), \($0.mac.detail)" }
        + [devices.joined].compactMap { $0.map { "\($0), \(devices.paired)" } }
    }
  }
}
