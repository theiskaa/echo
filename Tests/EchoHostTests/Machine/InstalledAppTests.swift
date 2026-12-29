import Foundation
import Testing

@testable import EchoHost

struct InstalledAppTests {
  @Test("apps are named once a place, in the order Finder sorts them, without their extension")
  func listed() {
    let folder = "/Applications/"
    let places = ["Xcode.app", "app 10.app", "App 2.app", "Xcode.app/"]
      .map { URL(filePath: folder + $0, directoryHint: .isDirectory) }
    let apps = InstalledApp.listed(places) { path in
      let name = path.dropFirst(folder.count)
      return name.last == "/" ? String(name.dropLast()) : String(name)
    }
    #expect(apps.map(\.name) == ["App 2", "app 10", "Xcode"])
  }
}
