import Foundation

/// A folder the person keeps brought files in, one for each Mac, as an iPhone or iPad keeps them in its Documents,
/// which the Files app shows: each item that arrived whole moves in under its own name, or a free one beside what is
/// there (``FreeName``), never over anything, and nothing in it is ever removed. A name that could reach outside it
/// is never used, and a folder that is a link, or no folder at all, is never written through.
public enum SavedFolder {
  // What a Mac's folder is called when nothing of its name can be used.
  private static let unnamed = "Mac"
  // A name is at most this many bytes on APFS.
  private static let longest = 255

  /// Whether a name stays inside the folder it is put in: not empty, not `.` or `..`, and with no `/` or NUL, byte
  /// for byte, as the file system reads it.
  ///
  /// - Parameter name: The name.
  /// - Returns: Whether it does.
  public static func isPlain(_ name: String) -> Bool {
    let bytes = Array(name.utf8)
    return !bytes.isEmpty && bytes != Array(".".utf8) && bytes != Array("..".utf8)
      && !bytes.contains(UInt8(ascii: "/")) && !bytes.contains(0)
  }

  /// The folder's name for a Mac's own: as the Mac is called, each `/`, `:` and NUL made a `-`, scalar by scalar, so
  /// a mark after one never hides it; with no space or dot at its start, so it is never hidden, `.` or `..`, and no
  /// space at its end; cut to fit at a character; "Mac" when nothing plain is left.
  ///
  /// - Parameter mac: The Mac's name.
  /// - Returns: The folder's name, always plain (``isPlain(_:)``) and never starting with a dot.
  public static func named(_ mac: String) -> String {
    var scalars = String.UnicodeScalarView(mac.unicodeScalars.map { "/:\0".unicodeScalars.contains($0) ? "-" : $0 })
    while let first = scalars.first, first == "." || first.properties.isWhitespace {
      scalars.removeFirst()
    }
    var name = String(scalars)
    while name.utf8.count > longest {
      name.removeLast()
    }
    while let last = name.unicodeScalars.last, last.properties.isWhitespace {
      name.unicodeScalars.removeLast()
    }
    return isPlain(name) && !name.hasPrefix(".") ? name : unnamed
  }
}
