import AppKit
import CoreMedia
import EchoLink
import EchoWire
import ScreenCaptureKit

/// ScreenCaptureKit's stream of one display in sRGB, without Echo's windows showing another Mac, and with the pointer
/// only for a viewer that watches. Each new picture goes to `deliver` on the capture queue, with the host time it was
/// on screen, when it came here and what changed in it; a still screen delivers nothing.
final class ScreenStream: NSObject, SCStreamOutput {
  // Sixty a second: what a desktop's changes need, and more than the link carries anyway, as frames are paced to it;
  // faster, on a 120 Hz display, would only spend power.
  private static let perSecond: Int32 = 60
  private static let fastest = CMTime(value: 1, timescale: perSecond)
  /// The time between two captures at their fastest, in nanoseconds of host time.
  static let interval = 1_000_000_000 / UInt64(perSecond)
  // The picture keeps only the newest capture, so one buffer is ever held here; the rest are ScreenCaptureKit's to
  // fill while that one is converted. Not measured: whether fewer ever leave a capture waiting, which needs Screen
  // Recording to time.
  private static let depth = 3

  private let stream: SCStream
  private let stops: StreamStops
  private let deliver: (Captured) -> Void
  private var reportedNoRects = false
  private let showingPointer: Bool
  // The display, whose size in points the part captured is measured in, read as each part is asked for: its mode may
  // change while the stream runs.
  private let display: CGDirectDisplayID
  // Its size in points as the stream was made, for a display no longer there to read.
  private let pointsAtStart: CGSize
  // What the stream captures now and how, which a picture taken afresh is taken with: changed as the stream takes a
  // new filter or part, and read by a picture taken meanwhile. A change whose caller gave up on it may still be taken
  // after a newer one, so each holds the newest asked for of those taken.
  private let taking = NSLock()
  private var filter: LatestAsked<SCContentFilter>
  private var configuration: LatestAsked<SCStreamConfiguration>

  /// Creates a stream, not yet started.
  ///
  /// - Parameters:
  ///   - plan: The windows left out of the picture, whether the pointer is drawn in it, its size in pixels, and the
  ///     part of the display captured.
  ///   - display: The display.
  ///   - queue: The capture queue, where pictures arrive.
  ///   - deliver: Receives each new picture.
  ///   - stopped: Called when macOS stops the stream, on no particular thread.
  init?(
    _ plan: Streaming.Plan,
    of display: SCDisplay,
    queue: DispatchQueue,
    deliver: @escaping (Captured) -> Void,
    stopped: @escaping @Sendable (HostError) -> Void
  ) {
    let (hidden, showingPointer) = (plan.hiding.screen.hidden, plan.showingPointer)
    let points = CGSize(width: display.width, height: display.height)
    let part = plan.region?.rect(in: points)
    let configuration = Self.configuration(size: plan.size, part: part, showingPointer: showingPointer)
    let filter = SCContentFilter(display: display, excludingWindows: hidden)
    let stops = StreamStops(stopped)
    let stream = SCStream(filter: filter, configuration: configuration, delegate: stops)
    self.stream = stream
    self.stops = stops
    self.filter = LatestAsked(filter)
    self.configuration = LatestAsked(configuration)
    self.showingPointer = showingPointer
    self.display = display.displayID
    pointsAtStart = points
    self.deliver = deliver
    super.init()
    do {
      try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
    } catch {
      return nil
    }
  }

  /// Starts capturing.
  ///
  /// - Throws: ``HostError/screenRecordingOff`` when the person hasn't allowed it, ``HostError/captureFailed`` when
  ///   ScreenCaptureKit fails otherwise.
  func start() async throws(HostError) {
    do {
      try await stream.startCapture()
    } catch {
      throw StreamStops.reason(error, screenRecording: CGPreflightScreenCaptureAccess())
    }
  }

  /// Captures at another size, or another part of the display, from now on, without stopping: what is left out stays
  /// left out. Pictures already on their way still come as before.
  ///
  /// - Parameters:
  ///   - size: The new size.
  ///   - region: The part of the display captured; none is all of it.
  /// - Returns: Whether the stream took it.
  func resize(to size: StreamSize, region: Region?) async -> Bool {
    let bounds = CGDisplayBounds(display).size
    let points = bounds.width > 0 && bounds.height > 0 ? bounds : pointsAtStart
    let configuration = Self.configuration(size: size, part: region?.rect(in: points), showingPointer: showingPointer)
    let ask = taking.withLock { self.configuration.ask() }
    do {
      try await stream.updateConfiguration(configuration)
      taking.withLock { self.configuration.answered(configuration, asked: ask) }
      return true
    } catch {
      Log.picture.error("The stream couldn't change size, so it starts again: \(error, privacy: .public)")
      return false
    }
  }

  private static func configuration(size: StreamSize, part: CGRect?, showingPointer: Bool) -> SCStreamConfiguration {
    let configuration = SCStreamConfiguration()
    configuration.width = size.width
    configuration.height = size.height
    if let part {
      configuration.sourceRect = part
    }
    configuration.pixelFormat = kCVPixelFormatType_32BGRA
    // Unsafe: an imported Core Graphics constant, never written.
    unsafe configuration.colorSpaceName = CGColorSpace.sRGB
    configuration.showsCursor = showingPointer
    configuration.captureResolution = .best
    configuration.minimumFrameInterval = fastest
    configuration.queueDepth = depth
    return configuration
  }

  /// Leaves out these windows from now on, as one opens or closes.
  ///
  /// - Parameters:
  ///   - hidden: The windows.
  ///   - display: The display captured.
  /// - Returns: Whether the stream took the new filter.
  func hide(_ hidden: [SCWindow], on display: SCDisplay) async -> Bool {
    let filter = SCContentFilter(display: display, excludingWindows: hidden)
    let ask = taking.withLock { self.filter.ask() }
    do {
      try await stream.updateContentFilter(filter)
      taking.withLock { self.filter.answered(filter, asked: ask) }
      return true
    } catch {
      Log.picture.error("The stream didn't take what it leaves out: \(error, privacy: .public)")
      return false
    }
  }

  /// A picture of what the stream captures now, taken afresh with its filter and configuration, so it leaves out what
  /// the stream leaves out and is of its part and size.
  ///
  /// - Returns: The picture; nil when none could be taken.
  func snapshot() async -> CVPixelBuffer? {
    let (filter, configuration) = taking.withLock { (self.filter.value, self.configuration.value) }
    do {
      return try await SCScreenshotManager.captureSampleBuffer(contentFilter: filter, configuration: configuration)
        .imageBuffer
    } catch {
      Log.picture.error("A picture couldn't be taken afresh: \(error, privacy: .public)")
      return nil
    }
  }

  /// Stops capturing.
  func stop() async {
    do {
      try await stream.stopCapture()
    } catch {
      Log.picture.error("The stream didn't stop: \(error, privacy: .public)")
    }
  }

  func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType) {
    let came = HostTime.now()
    guard type == .screen, Self.isNew(sample), let picture = sample.imageBuffer else {
      return
    }
    let time = sample.presentationTimeStamp.convertScale(1_000_000_000, method: .roundHalfAwayFromZero)
    let changed = ChangedArea(
      changed(in: sample),
      width: CVPixelBufferGetWidth(picture),
      height: CVPixelBufferGetHeight(picture)
    )
    deliver(Captured(picture: picture, at: UInt64(max(0, time.value)), came: came, changed: changed))
  }

  // ScreenCaptureKit also sends idle and blank samples; only these hold a new picture.
  private static func isNew(_ sample: CMSampleBuffer) -> Bool {
    let key = CMSampleBuffer.PerSampleAttachmentsDictionary.Key(
      rawValue: SCStreamFrameInfo.status.rawValue as CFString
    )
    let info = sample.sampleAttachments.first?[key]
    guard let raw = info as? Int, let status = SCFrameStatus(rawValue: raw) else {
      return false
    }
    return status == .complete || status == .started
  }

  // The redrawn and moved rectangles, in pixels; nil when ScreenCaptureKit gave none, and the whole picture counts.
  // The header documents them as CGRect in NSValue; dictionaries are taken too, as other macOS versions give them.
  private func changed(in sample: CMSampleBuffer) -> [CGRect]? {
    let key = CMSampleBuffer.PerSampleAttachmentsDictionary.Key(
      rawValue: SCStreamFrameInfo.dirtyRects.rawValue as CFString
    )
    let value = sample.sampleAttachments.first?[key]
    let values = value as? [NSValue]
    let dictionaries = value as? [CFDictionary]
    let rects = values?.map(\.rectValue) ?? dictionaries?.compactMap { CGRect(dictionaryRepresentation: $0) }
    guard let rects else {
      if !reportedNoRects {
        reportedNoRects = true
        Log.picture.error("ScreenCaptureKit gave no changed rectangles; every frame counts as the whole screen")
      }
      return nil
    }
    return rects
  }
}
