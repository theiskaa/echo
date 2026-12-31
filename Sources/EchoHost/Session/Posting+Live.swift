import CoreGraphics
import EchoLink
import EchoWire
import Foundation
import Synchronization

extension Posting {
  /// Input through `CGEvent` on this Mac, and its clipboard; without an event source, nothing can be posted.
  ///
  /// - Parameters:
  ///   - opening: The guard's opening for the drop's own events.
  ///   - hidden: Where the drop's panel is left out of the picture.
  /// - Returns: The posting.
  @MainActor
  static func live(opening: DropOpening, hidden: HiddenWindows) -> Posting {
    let clipboard = Clipboard(skipsCurrent: true)
    let clock = ContinuousClock()
    let dropper = PostedDrop(
      opening: opening,
      hidden: hidden,
      pause: { try await clock.sleep(for: $0) },
      elapsed: clock.elapsed()
    )
    let (refusals, refuse) = AsyncStream<SystemAction>.makeStream()
    let (exits, exit) = AsyncStream<HeldPress?>.makeStream()
    let (notOpened, tellNotOpened) = AsyncStream<UInt32>.makeStream()
    let (windowsPlaced, tellPlaced) = AsyncStream<WindowPlaced>.makeStream()
    let here = ThingsHere.live(
      notOpened: { tellNotOpened.yield($0) },
      placed: { tellPlaced.yield($0) }
    )
    let drags = DragLook.live
    let poster = InputPoster(
      clipboard: clipboard,
      opening: .live,
      shortcuts: .live,
      refused: { refuse.yield($0) },
      here: here,
      notOpened: { tellNotOpened.yield($0) },
      dropping: { files, point, goes in await dropper.drop(files, at: point, while: goes) },
      dragCount: { await drags.count() },
      exited: { exit.yield($0) },
      button: {
        (
          session: CGEventSource.buttonState(.combinedSessionState, button: .left),
          hardware: CGEventSource.buttonState(.hidSystemState, button: .left)
        )
      }
    )
    // Unstructured: the poster's queue runs for the session; `finish` ends it after letting go of everything.
    let working = Task { await poster?.work() }
    let layouts = LayoutWatch { poster?.layout($0) }
    // Every change kept: a lid closed and opened before the session reads them must still say both, as the opening
    // is what asks the picture again.
    let (lids, reportLid) = AsyncStream<Bool>.makeStream()
    let lid = LidWatch { reportLid.yield($0) }
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    let told = Mutex(LockNotice.none)
    let watch = LockWatch { lock in
      poster?.lock(lock.isLocked)
      // A closed lid locks the screen as it sleeps the Mac, so the lid is read again as the lock changes.
      lid.check()
      // Numbered and told under one lock, so a notice read at once is never older than one told after it.
      told.withLock { told in
        told = LockNotice(locked: lock.isLocked, number: told.number + 1, atLockScreen: lock == .locked)
        report.yield(told)
      }
    }
    let (focuses, focused) = AsyncStream<Focus>.makeStream(bufferingPolicy: .bufferingNewest(1))
    let placed = Mutex<UInt64?>(nil)
    let focus = FocusWatch(
      source: .live,
      placed: { followed in placed.withLock { $0 = followed ? HostTime.now() : nil } },
      report: { focused.yield($0) }
    )
    return Posting(
      post: { poster?.post($0) ?? (false, 0) },
      hold: { poster?.hold($0) },
      show: { poster?.show($0, place: $1) },
      mayControl: { poster?.mayControl ?? false },
      point: { x, y in await poster?.point(x: x, y: y) },
      drop: { files, point in await poster?.drop(files, at: point) ?? false },
      copied: {
        let copy = await clipboard.copied(asking: false, files: true)
        return await copy?.asPNG()
      },
      again: { await clipboard.again() },
      copyCount: { await clipboard.count },
      skipCopies: { count in
        await MainActor.run { clipboard.skip(through: count ?? clipboard.count) }
      },
      copiesSeen: { await clipboard.seenThrough },
      paste: pasting(on: poster),
      drags: drags,
      locks: locks,
      pointerShape: { await PointerShapes.current() },
      keyRepeat: {
        let pace = await RepeatRead.now()
        poster?.pace(pace)
        return pace
      },
      follow: { display, asking in await focus.follow(display.map(CGDisplayBounds), asking: asking) },
      look: { look, goes in
        await MainActor.run {
          // Asked here, on the main actor, as the session may be handed over on the way.
          if goes() {
            focus.look(look)
          }
        }
      },
      settled: { await poster?.settled() },
      focuses: focuses,
      focusPlaced: { placed.withLock { $0 } },
      refusals: refusals,
      here: here,
      notOpened: notOpened,
      tellNotOpened: { tellNotOpened.yield($0) },
      windowsPlaced: windowsPlaced,
      pressed: { poster?.pressed },
      exits: exits,
      lockState: { poster?.lockState ?? (false, 0) },
      lockNotice: { told.withLock { $0 } },
      unlocks: { open in
        poster?.unlocks(open)
        if open {
          DisplayWake.now()
        }
      },
      lids: lids,
      cut: { poster?.cut() },
      release: {
        poster?.finish()
        await working.value
      },
      finish: {
        watch.stop()
        lid.stop()
        reportLid.finish()
        await layouts.stop()
        report.finish()
        await focus.follow(nil)
        focused.finish()
        poster?.finish()
        await working.value
        refuse.finish()
        tellNotOpened.finish()
        tellPlaced.finish()
        exit.finish()
      }
    )
  }

  /// Pastes on `poster` as ``paste`` says, its answer kept as it is: nil once pasted. With no poster nothing goes.
  ///
  /// - Parameter poster: The poster, if macOS gave an event source.
  /// - Returns: The paste.
  static func pasting(on poster: InputPoster?) -> Paste {
    { pasted, goes in
      guard let poster else {
        return .cancelled
      }
      return await poster.paste(pasted, while: goes)
    }
  }
}
