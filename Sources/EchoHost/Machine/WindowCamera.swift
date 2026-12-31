import CoreGraphics
import EchoWire
import Foundation
import ScreenCaptureKit

/// Takes a picture of one window on this Mac, whatever stands in front of it, for a viewer that asked. What the window
/// server lists is read once an ask.
actor WindowCamera {
  private var ask: UInt32 = 0
  private var windows: [SCWindow] = []

  /// Takes one.
  ///
  /// - Parameter wanted: The window, and the size its picture shows at.
  /// - Returns: Its top as a JPEG; nil where it can't be taken, or takes too many bytes however it is made.
  func picture(_ wanted: WindowPictureWanted) async -> Data? {
    let began = ContinuousClock.now
    guard let window = await window(wanted) else {
      return nil
    }
    let filter = SCContentFilter(desktopIndependentWindow: window)
    let scale = CGFloat(filter.pointPixelScale)
    guard let shot = WindowShot(of: filter.contentRect.size, scale: scale, for: wanted) else {
      return nil
    }
    let whole: CGImage
    do {
      whole = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: Self.taking(shot))
    } catch {
      Log.sharing.error("A window's picture couldn't be taken: \(error.localizedDescription, privacy: .public)")
      return nil
    }
    let jpeg = WindowJPEG.made(of: whole, keeping: shot.kept)
    Log.sharing.debug("Took a window's picture, \(jpeg?.count ?? 0) bytes, in \(ContinuousClock.now - began)")
    return jpeg
  }

  private func window(_ wanted: WindowPictureWanted) async -> SCWindow? {
    if wanted.ask != ask {
      do {
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
        windows = content.windows
        ask = wanted.ask
      } catch {
        Log.sharing.error("The windows couldn't be read: \(error.localizedDescription, privacy: .public)")
        return nil
      }
    }
    return windows.first { $0.windowID == wanted.window }
  }

  private static func taking(_ shot: WindowShot) -> SCStreamConfiguration {
    let configuration = SCStreamConfiguration()
    configuration.width = shot.width
    configuration.height = shot.height
    configuration.scalesToFit = true
    configuration.showsCursor = false
    configuration.ignoreShadowsSingleWindow = true
    configuration.ignoreGlobalClipSingleWindow = true
    // Its sheets and panels stay out: only the window named was asked whether it may be shown.
    configuration.includeChildWindows = false
    // Unsafe: an imported Core Graphics constant, never written.
    unsafe configuration.colorSpaceName = CGColorSpace.sRGB
    return configuration
  }
}
