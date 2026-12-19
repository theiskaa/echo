import EchoLink

/// Clears the folders of visits left, one at a time and off the main actor: on a Mac a clear also sizes every kept
/// file, 34 ms at 16,000 of them on an M5 Pro, and two clears at once could each pick the same stale kept folder, the
/// second then throwing away a new one made meanwhile under its name.
actor FolderClearing {
  /// Throws away what `folder` still holds, once the clear before it is done.
  func clear(_ folder: ArrivalFolder?) {
    folder?.clear()
  }
}
