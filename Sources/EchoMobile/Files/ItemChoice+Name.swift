import EchoFront
import Foundation
import UniformTypeIdentifiers

extension ItemChoice {
  /// The name an item's copy goes by: the app's name for it, made one short name of a file, with the extension of the
  /// type taken where it has none. A picture keeps the app's name, or is called as a pasted picture is, as a PNG. An
  /// app's name is a title it shows, which may hold a slash or start with a dot: each slash or colon becomes a dash,
  /// and leading dots and spaces go, so the name is never a path or hidden.
  ///
  /// - Parameter name: The app's name for it, if any.
  /// - Returns: The name; nil for a file the app gives no name, which keeps the name of the file it writes.
  func fileName(named name: String?) -> String? {
    let safe = name.flatMap(Self.safe)
    switch self {
    case .file(let type):
      return safe.map { Self.withExtension($0, of: type) }
    case .picture:
      guard let safe else {
        return ViewerWords.pastedPicture
      }
      return Self.stem(safe) + "." + Self.pictureExtension
    }
  }

  // The extension a picture made a PNG takes.
  private static let pictureExtension = "png"

  // The most bytes of a name before its extension, well within the 255 a file's name may have.
  private static let longestName = 200

  // Whether a character is a control character, which no name of a file holds.
  private static func isControl(_ scalar: Unicode.Scalar) -> Bool {
    scalar.properties.generalCategory == .control
  }

  // A name made one name of a file: never a path, never hidden, never empty, and short enough for any disk.
  private static func safe(_ name: String) -> String? {
    var safe = ""
    for character in name where !character.isNewline && !character.unicodeScalars.contains(where: isControl) {
      let next = character == "/" || character == ":" ? "-" : String(character)
      guard safe.utf8.count + next.utf8.count <= longestName else {
        break
      }
      safe += next
    }
    let trimmed = safe.drop { $0 == "." || $0.isWhitespace }
    return trimmed.isEmpty ? nil : String(trimmed)
  }

  // The name with the type's extension, unless it ends in one of the type's own already.
  private static func withExtension(_ name: String, of type: String) -> String {
    guard let type = UTType(type), let preferred = type.preferredFilenameExtension else {
      return name
    }
    let own = (name as NSString).pathExtension
      .lowercased()
    let tags = type.tags[.filenameExtension] ?? []
    return tags.contains(own) ? name : name + "." + preferred
  }

  // The name without an extension, where it has one.
  private static func stem(_ name: String) -> String {
    let stem = (name as NSString).deletingPathExtension
    return stem.isEmpty ? name : stem
  }
}
