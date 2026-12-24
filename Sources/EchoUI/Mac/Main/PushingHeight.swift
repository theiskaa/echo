import SwiftUI

/// Lets a view that grows or shrinks push what stands under it: its height goes to the new one a step at a time, and
/// what is under it is laid out anew at each. A scroll view that an animation moves instead is left with its rows
/// between two pixels, up to a point and a half from where they belong (measured on macOS 27.0.1).
struct PushingHeight: ViewModifier {
  /// What the height goes on, as what comes or goes in the view does; nil for at once.
  let animation: Animation?
  // The view's own height, zero until it is first laid out.
  @State private var height: CGFloat = 0

  func body(content: Content) -> some View {
    content
      .fixedSize(horizontal: false, vertical: true)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { whole in
        withAnimation(height > 0 ? animation : nil) {
          height = whole
        }
      }
      .modifier(Step(animatableData: height))
  }

  private struct Step: ViewModifier, Animatable {
    var animatableData: CGFloat

    func body(content: Content) -> some View {
      content
        .frame(height: animatableData > 0 ? animatableData : nil, alignment: .top)
    }
  }
}
