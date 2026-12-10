#if DEBUG
  import Foundation

  /// Lines for a run on a device, on standard error, which `devicectl device process launch --console` shows: what
  /// the stage's pointer saw and what it sent, and, in Settings, what reaches the control shortcut's recorder and when
  /// Settings closes. A debug build's alone; a build that ships writes none.
  enum StageTrace {
    /// Writes a line.
    ///
    /// - Parameter line: The line.
    static func write(_ line: String) {
      FileHandle.standardError.write(Data((line + "\n").utf8))
    }
  }
#endif
