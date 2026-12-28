import ApplicationServices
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
    var frontChanged: ((pid_t?) -> Void)?
    var reads = 0
    var panel: pid_t?
    var element = 1
    var field = Focus.Field.text
    var caret: CGRect?
    var frame = CGRect(x: 0, y: 0, width: 500, height: 250)
    var timedOut = false
    var asked: [pid_t?] = []
    var later: [@MainActor () -> Void] = []

    var source: FocusSource {
      FocusSource(
        fronts: { changed in
          self.frontChanged = changed
          changed(1)
          return { self.frontChanged = nil }
        },
        observe: { app, changed in
          guard !self.refusing.contains(app) else {
            return nil
          }
          self.observed[app] = changed
          return { self.observed[app] = nil }
        },
        read: { app in
          self.reads += 1
          return FocusRead(
            app: self.panel ?? app,
            element: self.element,
            frame: self.frame,
            window: CGRect(x: 0, y: 0, width: 500, height: 250),
            caret: self.caret,
            field: self.field,
            timedOut: self.timedOut
          )
        },
        asks: { self.asked.append($0) },
        after: { _, then in self.later.append(then) }
      )
    }
  }

  private func watch(_ apps: Apps, placed: Recorder<Bool> = Recorder()) -> (FocusWatch, Recorder<Focus>) {
    let told = Recorder<Focus>()
    return (FocusWatch(source: apps.source, placed: { placed.record($0) }, report: { told.record($0) }), told)
  }

  @Test("an app that refuses observers sends focus as all zero, and its focus is never read")
  func refused() {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, told) = watch(apps)
    watch.follow(display)
    #expect(told.all == [Focus(window: nil, caret: nil)])
    #expect(apps.reads == 0)
  }

  @Test("the focus is told at once and on each change, of the app in front only, and nothing is observed once stopped")
  func follows() throws {
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display)
    let half = try #require(Region(covering: window, on: display))
    #expect(told.all == [Focus(window: half, caret: nil, field: .text)])
    apps.field = .notText
    apps.observed[1]?()
    #expect(told.all.count == 2)
    apps.frontChanged?(2)
    #expect(Array(apps.observed.keys) == [2])
    #expect(told.all.count == 3)
    watch.follow(nil)
    #expect(apps.observed.isEmpty)
    #expect(apps.frontChanged == nil)
  }

  @Test("the same display's bounds followed again tell nothing, and new bounds, as after its mode changed, are told")
  func boundsAgain() throws {
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display)
    watch.follow(display)
    #expect(told.all.count == 1)
    let scaled = CGRect(x: 0, y: 0, width: 2000, height: 1000)
    watch.follow(scaled)
    let quarter = try #require(Region(covering: window, on: scaled))
    #expect(told.all.last?.window == quarter)
  }

  @Test("the turn goes up as another element or app has focus, never as following starts")
  func turns() {
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display)
    apps.observed[1]?()
    apps.field = .notText
    apps.observed[1]?()
    apps.element = 2
    apps.observed[1]?()
    apps.frontChanged?(2)
    #expect(told.all.map(\.field) == [.text, .text, .notText, .notText, .notText])
    #expect(told.all.map(\.turn) == [0, 0, 0, 1, 2])
  }

  @Test("focus is placed as following starts and with each new turn, never by a caret that moved, and no longer after")
  func placed() {
    let apps = Apps()
    let placed = Recorder<Bool>()
    let (watch, _) = watch(apps, placed: placed)
    watch.follow(display)
    apps.caret = CGRect(x: 10, y: 10, width: 1, height: 20)
    apps.observed[1]?()
    #expect(placed.all == [true])
    apps.element = 2
    apps.observed[1]?()
    #expect(placed.all == [true, true])
    watch.follow(nil)
    #expect(placed.all == [true, true, false])
  }

  @Test("a click on the element that has focus raises the turn, and a click elsewhere or a key only when it changed")
  func looks() {
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display)
    watch.look(.keys)
    watch.look(.click(x: .max, y: .max))
    watch.look(.click(x: 0, y: 0))
    apps.element = 2
    watch.look(.click(x: .max, y: .max))
    #expect(told.all.map(\.turn) == [0, 0, 0, 1, 2])
  }

  @Test("an app that didn't answer in time is looked at again only once it is heard from")
  func timedOut() {
    let apps = Apps()
    let (watch, _) = watch(apps)
    watch.follow(display)
    apps.timedOut = true
    watch.look(.keys)
    watch.look(.click(x: 0, y: 0))
    #expect(apps.reads == 2)
    apps.timedOut = false
    apps.observed[1]?()
    watch.look(.keys)
    #expect(apps.reads == 4)
  }

  @Test("a caret moving inside one field is observed and told each time it moves, with no new turn")
  func caretMoves() {
    #expect(FocusSource.changes.contains(kAXSelectedTextChangedNotification))
    let apps = Apps()
    let (watch, told) = watch(apps)
    watch.follow(display)
    let first = CGRect(x: 100, y: 100, width: 2, height: 20)
    let second = first.offsetBy(dx: 10, dy: 0)
    apps.caret = first
    apps.observed[1]?()
    apps.caret = second
    apps.observed[1]?()
    let carets = [first, second].map { Region(covering: $0, on: display) }
    #expect(told.all.map(\.caret) == [nil] + carets)
    #expect(told.all.map(\.turn) == [0, 0, 0])
  }

  @Test("a caret read off its field, as an app gives before it places it, is told at the field's top left")
  func caretOffField() {
    let apps = Apps()
    apps.frame = CGRect(x: 200, y: 150, width: 300, height: 30)
    apps.caret = .zero
    let (watch, told) = watch(apps)
    watch.follow(display)
    apps.caret = CGRect(x: 260, y: 155, width: 2, height: 20)
    apps.observed[1]?()
    apps.caret = .zero
    apps.field = .notText
    apps.observed[1]?()
    let start = Region(covering: CGRect(x: 200, y: 150, width: 1, height: 24), on: display)
    let typed = Region(covering: CGRect(x: 260, y: 155, width: 2, height: 20), on: display)
    #expect(told.all.map(\.caret) == [start, typed, nil])
  }

  @Test("a look finds a panel of another app holding the keyboard's focus over an app in front that refuses observers")
  func panel() {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, told) = watch(apps)
    watch.follow(display)
    apps.panel = 2
    watch.look(.keys)
    #expect(told.all.map(\.field) == [.unknown, .text])
  }

  @Test("while the viewer wants the focus, an app in front that refuses observers is asked for its tree, until it goes")
  func asksForTrees() {
    let apps = Apps()
    apps.refusing = [1, 2]
    let (watch, _) = watch(apps)
    watch.follow(display, asking: true)
    apps.frontChanged?(2)
    watch.follow(nil)
    #expect(apps.asked == [1, 2, nil])
  }

  @Test("an app that names its focus without a tree, or a viewer that only sees a part, has no tree asked for")
  func asksForNoTree() {
    let apps = Apps()
    let (watch, _) = watch(apps)
    watch.follow(display, asking: true)
    apps.refusing = [2]
    watch.follow(nil)
    watch.follow(display, asking: false)
    apps.frontChanged?(2)
    #expect(apps.asked == [nil, nil, nil, nil])
  }

  @Test("the viewer no longer wanting the focus lets the tree go, and wanting it again asks again")
  func askingChanges() {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, _) = watch(apps)
    watch.follow(display, asking: true)
    watch.follow(display, asking: false)
    watch.follow(display, asking: true)
    // Together with new bounds, as after the displays were arranged anew.
    let moved = display.offsetBy(dx: 1000, dy: 0)
    watch.follow(moved, asking: false)
    watch.follow(display, asking: true)
    #expect(apps.asked == [1, nil, 1, nil, 1])
  }

  @Test("an app asked for its tree is observed once it has built it, a while later, and its field told")
  func observedOnceItsTreeComes() throws {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, told) = watch(apps)
    watch.follow(display, asking: true)
    #expect(apps.later.count == 1)
    apps.later.removeFirst()()
    #expect(apps.later.count == 1)
    apps.refusing = []
    apps.later.removeFirst()()
    #expect(apps.later.isEmpty)
    let caret = CGRect(x: 100, y: 100, width: 2, height: 20)
    apps.caret = caret
    apps.observed[1]?()
    #expect(told.all.map(\.field) == [.unknown, .text, .text])
    #expect(told.all.last?.caret == Region(covering: caret, on: display))
  }

  @Test("an app that couldn't be observed as it came to the front is tried once more a while later, unasked")
  func observedLaterUnasked() {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, told) = watch(apps)
    watch.follow(display)
    apps.refusing = []
    #expect(apps.later.count == 1)
    apps.later.removeFirst()()
    #expect(Array(apps.observed.keys) == [1])
    #expect(apps.later.isEmpty)
    #expect(told.all.last?.field == .text)
  }

  @Test("an app asked for its tree is observed at a look before the wait is up, and one never asked is not")
  func observedAtALook() {
    let apps = Apps()
    apps.refusing = [1]
    let (watch, told) = watch(apps)
    watch.follow(display)
    apps.refusing = []
    watch.look(.keys)
    #expect(apps.observed.isEmpty)
    apps.refusing = [1]
    watch.follow(display, asking: true)
    apps.refusing = []
    watch.look(.keys)
    #expect(Array(apps.observed.keys) == [1])
    #expect(told.all.last?.field == .text)
  }
}
