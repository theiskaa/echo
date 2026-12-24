import SwiftUI

/// Echo's splash over a window's root: Echo's mark comes together on a ground as light or dark as the app, then its
/// ring opens onto the page, and its disc goes to one of the page's own (``SplashLandings``) and becomes it. It plays
/// once and takes itself out, so nothing ticks afterwards. A press before the page is ready takes it on to where the
/// ring opens, and a change of the room ends it. With Reduce Motion the mark stands, then the ground fades. VoiceOver
/// never meets it.
struct SplashView<Page: View>: View {
  let run: SplashRun
  /// Called once it is over, however it ends; at once where there is none.
  let ended: () -> Void
  /// The window's root, under it.
  let page: Page
  @Environment(\.accessibilityReduceMotion) private var calm
  @State private var landings = SplashLandings()
  // When it began, by its timeline's own dates, and in how large a room.
  @State private var began: (date: Date, room: CGSize)?
  // When the page's disc it was going to went, in seconds since it began.
  @State private var gone: Double?
  @State private var isOver = false

  var body: some View {
    page
      .environment(\.splashLandings, plays ? landings : nil)
      .overlay {
        if plays {
          GeometryReader { window in
            cover(window.frame(in: .global))
          }
          .ignoresSafeArea()
          .accessibilityHidden(true)
        }
      }
      .onChange(of: run, initial: true) { _, run in
        if run == .none {
          end()
        }
      }
  }

  private var plays: Bool {
    run != .none && !isOver
  }

  @ViewBuilder
  private func cover(_ room: CGRect) -> some View {
    if run == .runs {
      TimelineView(.animation) { timeline in
        let time = time(at: timeline.date)
        // With Reduce Motion the mark stands whole, its ring out.
        drawing(at: calm ? SplashTiming.fill : time, in: room)
          .opacity(SplashTiming.shows(at: time, calm: calm))
          .gesture(press(at: timeline.date))
          .allowsHitTesting(time < SplashTiming.letsThrough(calm: calm))
          .onChange(of: timeline.date, initial: true) { _, date in
            tick(date, in: room)
          }
      }
    } else {
      drawing(at: .zero, in: room)
    }
  }

  private func drawing(at time: Double, in room: CGRect) -> some View {
    SplashDrawing(
      time: time,
      landing: landings.landing.map { landing in
        SplashLanding(kind: landing.kind, disc: landing.disc.offsetBy(dx: -room.minX, dy: -room.minY))
      },
      rides: landings.rides,
      gone: gone
    )
    .contentShape(Rectangle())
  }

  private func time(at date: Date) -> Double {
    began.map { date.timeIntervalSince($0.date) } ?? .zero
  }

  // What a refresh's moment changes: nothing on most.
  private func tick(_ date: Date, in room: CGRect) {
    guard let began else {
      self.began = (date, room.size)
      return
    }
    let time = time(at: date)
    guard began.room == room.size, time < SplashTiming.ends(rides: landings.rides, calm: calm) else {
      end()
      return
    }
    if time >= SplashTiming.opens(calm: calm) {
      landings.open(in: calm ? nil : room)
    }
    if landings.isGone, gone == nil {
      gone = time
    }
    if time >= SplashTiming.lands(rides: landings.rides) {
      landings.land()
    }
  }

  // A press, as it lands, takes it to where the ring opens.
  private func press(at date: Date) -> some Gesture {
    DragGesture(minimumDistance: .zero)
      .onChanged { _ in
        let hurried = SplashTiming.hurries(calm: calm)
        if time(at: date) < hurried {
          began?.date = date.addingTimeInterval(-hurried)
        }
      }
  }

  private func end() {
    guard !isOver else {
      return
    }
    isOver = true
    ended()
  }
}

#if DEBUG
  #Preview("On a Mac, to a live Mac's dot") {
    PreviewStates.splashOnMac
  }

  #Preview("On iPhone, to the home's mark") {
    PreviewStates.splash(in: PreviewStates.splashPhone)
  }

  #Preview("On iPad") {
    PreviewStates.splash(in: PreviewStates.splashPad)
  }

  #Preview("On iPhone Duo's cover") {
    PreviewStates.splash(in: PreviewStates.splashCover)
  }

  #Preview("On iPhone Duo, inside") {
    PreviewStates.splash(in: PreviewStates.splashInside)
  }
#endif
