/// One choice for capture size, colour conversion, rate control and scheduling throughout a stream.
enum VideoMode: Sendable {
  case main444
  case main420

  static var current: Self {
    #if arch(x86_64)
      .main420
    #else
      .main444
    #endif
  }
}
