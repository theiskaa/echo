import CoreGraphics
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@MainActor
struct FocusWatchTests {
  private let display = CGRect(x: 0, y: 0, width: 1000, height: 500)
  private let window = CGRect(x: 0, y: 0, width: 500, height: 250)

  // An Accessibility that a test drives, with app 1 in front: which apps take observers, who observes and for what,
  // and the focus a read finds, in a panel of another app when one has the keyboard's focus.
  @MainActor
  private final class Apps {
    var refusing: Set<pid_t> = []
    var observed: [pid_t: () -> Void] = [:]
    var everything: [pid_t: Bool] = [:]
    var frontChanged: ((pid_t?) -> Void)?
    var reads = 0
    var panel: pid_t?
    var element = 1
    var field = Focus.Field.text
    var timedOut = false

    var source: FocusSource {
      FocusSource(
        fronts: { changed in
          self.frontChanged = changed
          changed(1)
          return { self.frontChanged = nil }
        },
        observe: { app, everything, changed in
          guard !self.refusing.contains(app) else {
            return nil
          }
          self.observed[app] = changed
          self.everything[app] = everything
          return { self.observed[app] = nil }
        },
        read: { app in
          self.reads += 1
          return FocusRead(
            app: self.panel ?? app,
            element: self.element,
            frame: CGRect(x: 0, y: 0, width: 500, height: 250),
            window: CGRect(x: 0, y: 0, width: 500, height: 250),
            field: self.field,
            timedOut: self.timedOut
          )
        }
      )
    }
  }

  private func watch(_ apps: Apps) -> (FocusWatch, Recorder<Focus>) {
    let told = Recorder<Focus>()
    return (FocusWatch(source: apps.source) { told.record($0) }, told)
  }

  @Test("an app that refuses observers sends focus as all zero, and its focus is never read")
  func refused() {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, told) = watch(apps)
    watch.follow(display, everything: true)
    #expect(told.all == [Focus(window: nil, caret: nil)])
    #expect(apps.reads == 0)
  }

  @Test("the focus is told at once and on each change, of the app in front only, and nothing is observed once stopped")
  func follows() throws {
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display, everything: true)
    let half = try #require(Region(covering: window, on: display))
    #expect(told.all == [Focus(window: half, caret: nil, field: .text)])
    apps.observed[1]?()
    #expect(told.all.count == 2)
    apps.frontChanged?(2)
    #expect(Array(apps.observed.keys) == [2])
    #expect(told.all.count == 3)
    watch.follow(nil, everything: false)
    #expect(apps.observed.isEmpty)
    #expect(apps.frontChanged == nil)
  }

  @Test("with no region only a changed field or turn is told, the turn going up as another element or app has focus")
  func turns() {
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display, everything: false)
    apps.observed[1]?()
    apps.field = .notText
    apps.observed[1]?()
    apps.element = 2
    apps.observed[1]?()
    apps.frontChanged?(2)
    #expect(told.all.map(\.field) == [.text, .notText, .notText, .notText])
    #expect(told.all.map(\.turn) == [0, 0, 1, 2])
  }

  @Test("a click on the element that has focus raises the turn, and a click elsewhere or a key only when it changed")
  func looks() {
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display, everything: false)
    watch.look(.keys)
    watch.look(.click(x: .max, y: .max))
    watch.look(.click(x: 0, y: 0))
    apps.element = 2
    watch.look(.click(x: .max, y: .max))
    #expect(told.all.map(\.turn) == [0, 1, 2])
  }

  @Test("an app that didn't answer in time is looked at again only once it is heard from")
  func timedOut() {
    let apps = Apps()
    let (watch, _) = watch(apps)
    watch.follow(display, everything: false)
    apps.timedOut = true
    watch.look(.keys)
    watch.look(.click(x: 0, y: 0))
    #expect(apps.reads == 2)
    apps.timedOut = false
    apps.observed[1]?()
    watch.look(.keys)
    #expect(apps.reads == 4)
  }

  @Test("with no region only focus and window changes are observed, and every change once a region shows")
  func observes() {
    let apps = Apps()
    let (watch, _) = watch(apps)
    watch.follow(display, everything: false)
    #expect(apps.everything[1] == false)
    watch.follow(display, everything: true)
    #expect(apps.everything[1] == true)
  }

  @Test("a look finds a panel of another app holding the keyboard's focus over an app in front that refuses observers")
  func panel() {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, told) = watch(apps)
    watch.follow(display, everything: false)
    apps.panel = 2
    watch.look(.keys)
    #expect(told.all.map(\.field) == [.unknown, .text])
  }
}
