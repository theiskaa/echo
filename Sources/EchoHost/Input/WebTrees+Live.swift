import AppKit
import ApplicationServices

extension WebTrees {
  /// The apps switched on on this Mac, shared by every session's watch; made, and any a copy of Echo no longer running
  /// left switched on switched off, at launch (``HostService/switchOffWebTrees()``).
  static let live = WebTrees(source: .live)
}

extension WebTrees.Source {
  // Where each copy of Echo keeps the apps it switched on, a file for each copy named by its process and launch,
  // beside Echo's other files.
  private static let folder = URL.applicationSupportDirectory
    .appending(path: "Echo", directoryHint: .isDirectory)
    .appending(path: "Web trees", directoryHint: .isDirectory)

  /// The apps' bundles through `NSRunningApplication`, their trees through Accessibility on the app's own element,
  /// and the apps switched on in a file for this copy of Echo in its folder in Application Support. No tree is
  /// switched either way while VoiceOver runs, which has every tree on and needs it kept so: one to switch off waits
  /// until VoiceOver stops.
  static var live: WebTrees.Source {
    let own = folder.appending(path: name(getpid()) ?? "\(getpid()).json")
    return WebTrees.Source(
      tree: tree,
      launched: launched,
      isOn: isOn,
      set: { app, tree, on in
        guard !NSWorkspace.shared.isVoiceOverEnabled else {
          return false
        }
        let element = FocusSource.answering(AXUIElementCreateApplication(app))
        let value = on ? kCFBooleanTrue : kCFBooleanFalse
        return AXUIElementSetAttributeValue(element, tree.attribute as CFString, value as CFTypeRef) == .success
      },
      left: {
        left()
          .flatMap(\.apps)
      },
      forgetLeft: {
        for file in left() {
          try? FileManager.default.removeItem(at: file.url)
        }
      },
      keep: { apps in
        guard !apps.isEmpty else {
          try? FileManager.default.removeItem(at: own)
          return !FileManager.default.fileExists(atPath: own.path(percentEncoded: false))
        }
        do {
          try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
          try JSONEncoder()
            .encode(apps)
            .write(to: own, options: .atomic)
          return true
        } catch {
          return false
        }
      }
    )
  }

  // When the app was launched, in seconds since 2001.
  private static func launched(_ app: pid_t) -> Double? {
    NSRunningApplication(processIdentifier: app)?.launchDate?.timeIntervalSinceReferenceDate
  }

  // A copy's file name: its process and when it was launched, to the millisecond.
  private static func name(_ copy: pid_t) -> String? {
    guard let launched = launched(copy) else {
      return nil
    }
    return "\(copy)-\(Int64(launched * 1000)).json"
  }

  // The files of copies of Echo no longer running, as their process ended or another has its number, with the apps
  // each kept.
  private static func left() -> [(url: URL, apps: [WebTrees.Switched])] {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
    return names.compactMap { file in
      let copy = file.split(separator: "-")
        .first
        .flatMap { pid_t($0) }
      guard let copy, name(copy) != file else {
        return nil
      }
      let url = folder.appending(path: file)
      let data = try? Data(contentsOf: url)
      let apps = data.flatMap { data in
        try? JSONDecoder()
          .decode([WebTrees.Switched].self, from: data)
      }
      return (url, apps ?? [])
    }
  }

  // The frameworks in the app's bundle, each looked at for Chromium's crash handler where the bundle's version keeps
  // it or where an older one did.
  private static func tree(_ app: pid_t) -> WebTree? {
    guard !NSWorkspace.shared.isVoiceOverEnabled,
      let bundle = NSRunningApplication(processIdentifier: app)?.bundleURL
    else {
      return nil
    }
    let frameworks = bundle.appending(path: "Contents/Frameworks", directoryHint: .isDirectory)
    let names = (try? FileManager.default.contentsOfDirectory(atPath: frameworks.path(percentEncoded: false))) ?? []
    return WebTree(frameworks: names) { name in
      let framework = frameworks.appending(path: name, directoryHint: .isDirectory)
      return ["Versions/Current/Helpers", "Helpers"].contains { helpers in
        FileManager.default.fileExists(
          atPath: framework.appending(path: "\(helpers)/chrome_crashpad_handler")
            .path(percentEncoded: false)
        )
      }
    }
  }

  // An Electron app's tree is on as either attribute says, as VoiceOver asks for it by Chromium's. An attribute the
  // app doesn't have, or has no value for, is off; any other answer, as from an app that didn't answer in time, says
  // nothing for certain.
  private static func isOn(_ app: pid_t, _ tree: WebTree) -> Bool? {
    let element = FocusSource.answering(AXUIElementCreateApplication(app))
    let names: Set = [tree.attribute, WebTree.browser.attribute]
    let read = names.map { name -> Bool? in
      let (answered, value) = FocusSource.answer(of: element, name)
      switch answered {
      case .success:
        return (value as? NSNumber)?.boolValue
      case .attributeUnsupported, .noValue:
        return false
      default:
        return nil
      }
    }
    if read.contains(true) {
      return true
    }
    return read.contains(nil) ? nil : false
  }
}
