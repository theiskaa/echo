/// The system's picker a palette row opened, whose files go to where the Mac's pointer is.
nonisolated enum FilePicker: Equatable {
  /// The Files picker, from Send Files….
  case files
  /// The Photos picker, from Send Photos….
  case photos
}
