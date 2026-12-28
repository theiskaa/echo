import EchoModel

extension MacIcon {
  /// The kind of device a name suggests, by its words, so "Dominik's MacBook" isn't taken for a mini, nor "Studio's
  /// iPad" for a Mac Studio; a phone for a word with "phone" in it, as "iPhone" or "WorkPhone"; a laptop when the name
  /// doesn't say. The notched MacBook is never guessed: only the person can tell it from an older one.
  ///
  /// - Parameter name: The name shown.
  /// - Returns: The icon to draw it with.
  package static func guess(_ name: String) -> MacIcon {
    let words = words(name)
    if words.contains("ipad") {
      return .iPad
    }
    if words.contains(where: { $0.contains("phone") }) {
      return .iPhone
    }
    return guessMac(name)
  }

  /// The kind of computer a name suggests, for a device known to be one: "Studio's iPad" is a Mac Studio, a name with
  /// Omarchy in it is drawn as its mark whatever else it says, and a laptop when the name doesn't say.
  ///
  /// - Parameter name: The name shown.
  /// - Returns: One of the computers' icons.
  package static func guessMac(_ name: String) -> MacIcon {
    let words = words(name)
    let said = Set(words)
    if said.contains("omarchy") {
      return .omarchy
    }
    if said.contains("imac") {
      return .iMac
    }
    if said.contains("display") {
      return .display
    }
    if said.contains("studio") {
      return .macStudio
    }
    if said.contains("mini") {
      return .macMini
    }
    let pairs = zip(words, words.dropFirst())
    if said.contains("macpro") || pairs.contains(where: { $0 == ("mac", "pro") }) {
      return .macPro
    }
    return .laptop
  }

  // A name's words, in lower case, split at anything but letters and digits.
  private static func words(_ name: String) -> [String] {
    name.lowercased()
      .split { !$0.isLetter && !$0.isNumber }
      .map(String.init)
  }
}
