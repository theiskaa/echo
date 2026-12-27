import EchoWire

/// A name not taken yet, as Finder names a second copy: `report 2.pdf`, then `report 3.pdf`; a folder or a name with
/// no extension, `notes 2`; a name whose only dot is its first, `.zshrc 2`.
public enum FreeName {
  /// How far the numbers go before giving up: a folder with that many copies of one name is no place to add another.
  public static let most = 9_999
  // A name is at most this many bytes in a message. APFS holds longer ones: 255 characters, whatever their bytes.
  private static let longest = 255

  /// A name as it may be sent and shown: what text can't hold dropped, and cut to fit at a character before its
  /// extension, so what arrives still opens in its app.
  ///
  /// - Parameter name: The name on this Mac.
  /// - Returns: The name as it goes; empty when nothing of it can.
  public static func fitted(_ name: String) -> String {
    let (stem, suffix) = split(name)
    return cut(WireText.fitted(stem), before: WireText.fitted(suffix))
  }

  /// The name numbered, before its extension, cut to fit at a character boundary.
  ///
  /// - Parameters:
  ///   - name: The name.
  ///   - number: The number, 2 or more.
  /// - Returns: The numbered name.
  public static func numbered(_ name: String, _ number: Int) -> String {
    let (stem, suffix) = split(name)
    return cut(stem, before: " \(number)" + suffix)
  }

  /// The name, then each numbered one in turn, until one that `taken` says is free.
  ///
  /// - Parameters:
  ///   - name: The name wanted.
  ///   - taken: Whether a name is taken.
  /// - Returns: The first free name; nil once ``most`` are taken.
  public static func free(_ name: String, taken: (String) -> Bool) -> String? {
    candidates(name)
      .first { !taken($0) }
  }

  /// The name, then each numbered one up to ``most``, each made only as it is tried, as the first is nearly always
  /// free.
  ///
  /// - Parameter name: The name wanted.
  /// - Returns: The names, in the order they are tried.
  public static func candidates(_ name: String) -> some Sequence<String> {
    (1...most).lazy
      .map { $0 == 1 ? name : numbered(name, $0) }
  }

  private static func cut(_ stem: String, before tail: String) -> String {
    var stem = stem
    while (stem + tail).utf8.count > longest, !stem.isEmpty {
      stem.removeLast()
    }
    return stem + tail
  }

  // The extension is from the last dot, unless that dot starts the name, or so much follows it that it is a sentence's
  // and a cut could leave nothing before it.
  private static func split(_ name: String) -> (stem: String, suffix: String) {
    guard let dot = name.lastIndex(of: "."), dot != name.startIndex, name[dot...].utf8.count <= longest / 2 else {
      return (name, "")
    }
    return (String(name[..<dot]), String(name[dot...]))
  }
}
