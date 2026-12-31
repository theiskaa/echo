import SwiftUI

/// Part of a large view, drawn on its own once the view around it is. What a view's functions return is drawn inside
/// it, and each modifier over it copies all of it again on the main thread's stack, of which iOS gives an app 1 MB.
struct Apart<Content: View>: View {
  @ViewBuilder let content: () -> Content

  var body: some View {
    content()
  }
}

#if DEBUG
  #Preview {
    Apart {
      Text("Studio")
    }
  }
#endif
