import SwiftUI

/// A view that draws nothing and tells what it reads of its environment as it is drawn.
struct EnvironmentReader<Value>: View {
  @Environment private var value: Value
  private let tell: (Value) -> Void

  /// Creates the view.
  ///
  /// - Parameters:
  ///   - path: What it reads.
  ///   - tell: Told what it read.
  init(_ path: KeyPath<EnvironmentValues, Value>, tell: @escaping (Value) -> Void) {
    _value = Environment(path)
    self.tell = tell
  }

  var body: some View {
    tell(value)
    return Color.clear
  }
}
