import EchoLink

extension ClipboardCopy {
  /// What was copied, as the log says it: its kind and size, never what it holds or a file's name.
  var logged: String {
    switch self {
    case .text(let text): "text of \(text.text.utf8.count) bytes"
    case .files(let urls): "\(urls.count) files or folders"
    case .picture(let png): "a picture of \(png.count) bytes"
    case .notAllowed: "a copy macOS asks before Echo reads"
    case .unusable(let miss): "a copy that can't go (\(miss))"
    }
  }
}
