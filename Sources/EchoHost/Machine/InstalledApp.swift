import Foundation

/// An app a person opens on this Mac: one in its folders for apps, or open now, as Finder is.
struct InstalledApp: Equatable, Sendable {
  /// Its name, as Finder shows it.
  let name: String
  /// Where it is.
  let url: URL

  private static let folders = [
    "/Applications", "/Applications/Utilities", "/System/Applications", "/System/Applications/Utilities",
    NSHomeDirectory() + "/Applications",
  ]

  /// Every app but Echo, by name.
  ///
  /// - Parameter running: The apps open now, never Echo.
  /// - Returns: The apps.
  static func all(running: [RunningApp]) -> [InstalledApp] {
    let files = FileManager.default
    // A folder that isn't there, as many Macs have none in the home folder, holds none.
    let inFolders = folders.flatMap { folder in
      let place = URL(filePath: folder, directoryHint: .isDirectory)
      let names = (try? files.contentsOfDirectory(atPath: folder)) ?? []
      return names.filter { $0.hasSuffix(".app") }
        .map { place.appending(path: $0, directoryHint: .isDirectory) }
    }
    let open = running.filter(\.isInDock)
      .compactMap(\.url)
    let apps = inFolders + open
    return listed(apps.filter { !RunningApp.isEcho($0) }, named: files.displayName(atPath:))
  }

  /// Apps by name, each place once.
  ///
  /// - Parameters:
  ///   - apps: Where they are.
  ///   - named: The name of the app at a path, with or without its extension.
  /// - Returns: The apps.
  static func listed(_ apps: [URL], named: (String) -> String) -> [InstalledApp] {
    let places = Dictionary(apps.map { ($0.standardizedFileURL.path(percentEncoded: false), $0) }) { first, _ in first }
    return places.map { path, app in
      let name = named(path)
      return InstalledApp(name: name.hasSuffix(".app") ? String(name.dropLast(4)) : name, url: app)
    }
    .sorted { one, other in
      let order = one.name.localizedStandardCompare(other.name)
      return order == .orderedSame ? one.url.path() < other.url.path() : order == .orderedAscending
    }
  }
}
