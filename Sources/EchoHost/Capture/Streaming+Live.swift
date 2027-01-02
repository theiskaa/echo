import EchoLink
import ScreenCaptureKit

extension Streaming {
  /// ScreenCaptureKit's listing and stream, VideoToolbox's converter and encoder, and this Mac's clock.
  static var live: Streaming {
    Streaming(
      mode: .current,
      list: { hiding async throws(HostError) in
        let screen = try await Screen.current(hiding: hiding)
        let displays = screen.displays.map { display in
          Listing.Display(
            id: display.displayID,
            points: { CGDisplayBounds(display.displayID).size },
            pixels: { Screen.pixels(of: display) }
          )
        }
        return Listing(displays: displays, hidden: Set(screen.hidden.map(\.windowID)), screen: screen)
      },
      open: { plan, queue, deliver, stopped in
        guard let display = plan.hiding.screen.displays.first(where: { $0.displayID == plan.display.id }),
          let stream = ScreenStream(
            plan,
            of: display,
            queue: queue,
            deliver: deliver,
            stopped: { reason in
              // Unstructured: macOS reports a stop on its own thread; the picture hears it on its own actor, and the
              // task runs to its end on its own.
              Task { await stopped(reason) }
            }
          )
        else {
          return nil
        }
        return Stream(
          start: { () async throws(HostError) in try await stream.start() },
          resize: { await stream.resize(to: $0, region: $1, showingPointer: $2) },
          hide: { listing in await stream.hide(listing.screen.hidden, on: display) },
          stop: { await stream.stop() },
          snapshot: { await stream.snapshot() }
        )
      },
      converter: { size in
        guard let converter = PixelConverter(width: size.width, height: size.height) else {
          return nil
        }
        return { converter.convert($0) }
      },
      encoder: { size in
        guard let encoder = FrameEncoder(width: size.width, height: size.height) else {
          return nil
        }
        return { picture, request, done in encoder.encode(picture, as: request, done: done) }
      },
      now: { HostTime.now() },
      pause: { try await Task.sleep(for: $0) }
    )
  }
}
