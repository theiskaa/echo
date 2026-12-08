import CoreGraphics
import EchoWire
import Synchronization
import Testing

@testable import EchoHost

@MainActor
struct FocusWatchTests {
  private let display = CGRect(x: 0, y: 0, width: 1000, height: 500)
  private let window = CGRect(x: 0, y: 0, width: 500, height: 250)

  // An Accessibility that a test drives: the app in front, which apps take observers, and who observes.
  @MainActor
  private final class Apps {
    var front: pid_t? = 1
    var refusing: Set<pid_t> = []
    var observed: [pid_t: () -> Void] = [:]
    var frontChanged: (() -> Void)?
    var reads = 0

    var source: FocusSource {
      FocusSource(
        front: { self.front },
        fronts: { changed in
          self.frontChanged = changed
          return { self.frontChanged = nil }
        },
        observe: { app, changed in
          guard !self.refusing.contains(app) else {
            return nil
          }
          self.observed[app] = changed
          return { self.observed[app] = nil }
        },
        rects: { _ in
          self.reads += 1
          return (CGRect(x: 0, y: 0, width: 500, height: 250), nil)
        }
      )
    }
  }

  @Test("an app that refuses observers sends focus as all zero, and its focus is never read")
  func refused() {
    let apps = Apps()
    apps.refusing = [1]
    let told = Mutex<[Focus]>([])
    let watch = FocusWatch(source: apps.source) { focus in told.withLock { $0.append(focus) } }
    watch.follow(display)
    #expect(told.withLock { $0 } == [Focus(window: nil, caret: nil)])
    #expect(apps.reads == 0)
  }

  @Test("the focus is told at once and on each change, of the app in front only, and nothing is observed once stopped")
  func follows() throws {
    let apps = Apps()
    let told = Mutex<[Focus]>([])
    let watch = FocusWatch(source: apps.source) { focus in told.withLock { $0.append(focus) } }
    watch.follow(display)
    let half = try #require(Region(covering: window, on: display))
    #expect(told.withLock { $0 } == [Focus(window: half, caret: nil)])
    apps.observed[1]?()
    #expect(told.withLock { $0.count } == 2)
    apps.front = 2
    apps.frontChanged?()
    #expect(Array(apps.observed.keys) == [2])
    #expect(told.withLock { $0.count } == 3)
    watch.follow(nil)
    #expect(apps.observed.isEmpty)
    #expect(apps.frontChanged == nil)
  }
}
