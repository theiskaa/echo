@testable import EchoLink

extension FrameQueue.Iterator {
  /// The reader is done with the frame it took, as ``FrameQueue/passedOn()`` says.
  func passedOn() {
    queue.passedOn()
  }
}
