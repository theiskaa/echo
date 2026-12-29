import ApplicationServices

extension ThingsReader {
  // What a menu's item is asked, at once, in the order it is read back.
  private static let asked = [
    kAXTitleAttribute, kAXEnabledAttribute, kAXChildrenAttribute, kAXMenuItemCmdCharAttribute,
    kAXMenuItemCmdGlyphAttribute, kAXMenuItemCmdModifiersAttribute,
  ]

  /// Reads one item of a menu bar.
  ///
  /// - Parameter item: The item.
  /// - Returns: What it says of itself; nil when its app doesn't answer in time.
  static func read(_ item: AXUIElement) -> MenuWalk<AXUIElement>.Read? {
    var values: CFArray?
    // Unsafe: the values are written through a pointer to a local that outlives the call.
    let answer = unsafe AXUIElementCopyMultipleAttributeValues(item, asked as CFArray, [], &values)
    guard answer == .success, let values = values as? [AnyObject], values.count == asked.count else {
      return nil
    }
    let children = values[2] as? [AXUIElement] ?? []
    let keys = MenuKeys.text(
      character: values[3] as? String,
      glyph: values[4] as? Int,
      modifiers: values[5] as? Int ?? 0
    )
    return MenuWalk.Read(
      title: values[0] as? String ?? "",
      isOn: values[1] as? Bool ?? true,
      keys: keys,
      children: children.map(FocusSource.answering)
    )
  }

  /// A window's title.
  ///
  /// - Parameter window: The window.
  /// - Returns: Its title; nil when it says none.
  static func title(of window: AXUIElement) -> String? {
    FocusSource.answer(of: window, kAXTitleAttribute).1 as? String
  }

  /// Where a window is.
  ///
  /// - Parameter window: The window.
  /// - Returns: Its frame, in global points from the top left; nil when it doesn't say.
  static func frame(of window: AXUIElement) -> CGRect? {
    guard
      let origin = FocusSource.value(FocusSource.answer(of: window, kAXPositionAttribute).1, .cgPoint, CGPoint.zero),
      let size = FocusSource.value(FocusSource.answer(of: window, kAXSizeAttribute).1, .cgSize, CGSize.zero)
    else {
      return nil
    }
    return CGRect(origin: origin, size: size)
  }

  /// An answer that is an element, asked to answer in time itself.
  ///
  /// - Parameter value: The answer.
  /// - Returns: The element; nil for anything else.
  static func element(_ value: CFTypeRef?) -> AXUIElement? {
    guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else {
      return nil
    }
    // Unsafe: its type was just checked.
    return FocusSource.answering(unsafe unsafeDowncast(value, to: AXUIElement.self))
  }
}
