import AppKit
import ApplicationServices

extension WebTrees {
  /// The apps switched on on this Mac, shared by every session's watch; made, and any left switched on before switched
  /// off, at launch (``HostService/switchOffWebTrees()``) or as a watch first follows an app.
  static let live = WebTrees(source: .live)
}

extension WebTrees.Source {
  // Where the apps switched on are kept, beside Echo's other files.
  private static let file = URL.applicationSupportDirectory
    .appending(path: "Echo", directoryHint: .isDirectory)
    .appending(path: "web-trees.json")

  /// The apps' bundles through `NSRunningApplication`, their trees through Accessibility on the app's own element,
  /// and the apps switched on in a file in Echo's folder in Application Support. No app is asked while VoiceOver
  /// runs, which has every tree on and needs it kept so.
  static var live: WebTrees.Source {
    WebTrees.Source(
      tree: tree,
      launched: { NSRunningApplication(processIdentifier: $0)?.launchDate?.timeIntervalSinceReferenceDate },
      isOn: isOn,
      set: { app, tree, on in
        let element = FocusSource.answering(AXUIElementCreateApplication(app))
        let value = on ? kCFBooleanTrue : kCFBooleanFalse
        return AXUIElementSetAttributeValue(element, tree.attribute as CFString, value as CFTypeRef) == .success
      },
      kept: {
        guard let data = try? Data(contentsOf: file) else {
          return []
        }
        let apps = try? JSONDecoder()
          .decode([WebTrees.Switched].self, from: data)
        return apps ?? []
      },
      keep: { apps in
        guard !apps.isEmpty else {
          try? FileManager.default.removeItem(at: file)
          return
        }
        let folder = file.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? JSONEncoder()
          .encode(apps)
          .write(to: file, options: .atomic)
      }
    )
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

  // An Electron app's tree is on as either attribute says, as VoiceOver asks for it by Chromium's.
  private static func isOn(_ app: pid_t, _ tree: WebTree) -> Bool? {
    let element = FocusSource.answering(AXUIElementCreateApplication(app))
    let names: Set = [tree.attribute, WebTree.browser.attribute]
    let read = names.map { name in
      FocusSource.attribute(of: element, name)
        .flatMap { ($0 as? NSNumber)?.boolValue }
    }
    return read.contains(true) ? true : read.contains(false) ? false : nil
  }
}
