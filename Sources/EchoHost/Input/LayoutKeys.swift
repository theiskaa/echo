import Carbon.HIToolbox
import Foundation

/// The one reader of this Mac's keyboard layouts, for ``LayoutTable``: the layout in use (which an input method such as
/// Japanese types through) and the ASCII-capable one beside it, each key read with `UCKeyTranslate` in four modifier
/// states. Text Input Sources is main-thread only, so it reads on the main actor, once as it starts and again each
/// time the input source changes, never in between. Nothing here selects or changes an input source.
@MainActor
final class LayoutKeys: NSObject {
  // The key codes a layout is read over.
  private static let codes = UInt16(0)..<128
  // ⇧ and ⌘ as `UCKeyTranslate` takes modifiers: Carbon's bits shifted right by 8.
  private static let shift = UInt32(shiftKey >> 8)
  private static let command = UInt32(cmdKey >> 8)
  // The most UTF-16 units one key types.
  private static let longest = 4

  private let changed: @Sendable (LayoutTable) -> Void

  /// Starts reading; `changed` is called with the layouts now first.
  ///
  /// - Parameter changed: Called with each new table.
  init(_ changed: @escaping @Sendable (LayoutTable) -> Void) {
    self.changed = changed
    super.init()
    // Delivered at once even while Echo isn't the active app, which AppKit would otherwise hold back.
    DistributedNotificationCenter.default()
      .addObserver(
        self,
        selector: #selector(selected),
        name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
        object: nil,
        suspensionBehavior: .deliverImmediately
      )
    changed(Self.read())
  }

  /// Stops reading.
  func stop() {
    DistributedNotificationCenter.default()
      .removeObserver(self)
  }

  @objc private nonisolated func selected() {
    // Unstructured: a hop to the main actor, where the layouts are read, that runs to its end on its own.
    Task { @MainActor in
      changed(Self.read())
    }
  }

  private static func read() -> LayoutTable {
    // Unsafe: each source is copied for `maps`, which takes it over retained.
    unsafe LayoutTable(
      layout: maps(TISCopyCurrentKeyboardLayoutInputSource()),
      ascii: maps(TISCopyCurrentASCIICapableKeyboardLayoutInputSource())
    )
  }

  private static func maps(_ copied: Unmanaged<TISInputSource>?) -> LayoutMaps {
    // Unsafe: the source is handed over retained by the copy.
    guard let source = unsafe copied?.takeRetainedValue(), let data = layoutData(source) else {
      return LayoutMaps()
    }
    return LayoutMaps(
      plain: typed(data, modifiers: 0),
      shift: typed(data, modifiers: shift),
      command: typed(data, modifiers: command),
      commandShift: typed(data, modifiers: command | shift)
    )
  }

  // A source's layout data, a `CFData` the source owns, held here.
  private static func layoutData(_ source: TISInputSource) -> Data? {
    withExtendedLifetime(source) {
      // Unsafe: the property is the source's own, which lives on with the source until it is held here.
      guard let property = unsafe TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else {
        return nil
      }
      return unsafe Unmanaged<CFData>.fromOpaque(property)
        .takeUnretainedValue() as Data
    }
  }

  // What each key types with these modifiers, dead keys giving their own character.
  private static func typed(_ data: Data, modifiers: UInt32) -> [UInt16: String] {
    let keyboard = UInt32(LMGetKbdType())
    // Unsafe: the layout is read only inside the closure, while `data` holds its bytes, and each call writes at most
    // `longest` units into a buffer of that size.
    return unsafe data.withUnsafeBytes { bytes in
      guard let layout = unsafe bytes.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else {
        return [:]
      }
      var typed: [UInt16: String] = [:]
      for code in codes {
        var dead: UInt32 = 0
        var length = 0
        var units = [UniChar](repeating: 0, count: longest)
        let status = unsafe UCKeyTranslate(
          layout,
          code,
          UInt16(kUCKeyActionDown),
          modifiers,
          keyboard,
          OptionBits(kUCKeyTranslateNoDeadKeysMask),
          &dead,
          longest,
          &length,
          &units
        )
        if status == noErr, length > 0 {
          typed[code] = String(decoding: units.prefix(length), as: UTF16.self)
        }
      }
      return typed
    }
  }
}
