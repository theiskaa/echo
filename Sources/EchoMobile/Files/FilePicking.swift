#if os(iOS)
  import EchoFront
  import SwiftUI
  import UniformTypeIdentifiers

  /// The Files picker, while Send Files… has it up: several files, and folders where the picker offers them, go to the
  /// Mac as files let go on its picture do, under the name of the first, once copied into a folder of Echo's own; a
  /// picker that failed says so, apart from what was picked.
  struct FilePicking: ViewModifier {
    /// Whether it is up.
    let isPresented: Bool
    /// Receives what was picked; nil for nothing.
    let picked: (Dropped?) -> Void
    /// Hears that the picker failed.
    let failed: () -> Void

    func body(content: Content) -> some View {
      content
        .fileImporter(
          isPresented: Binding(get: { isPresented }, set: { _ in }),
          allowedContentTypes: [.item, .folder],
          allowsMultipleSelection: true
        ) { result in
          switch result {
          case .success(let urls): picked(PickedCopy.dropped(urls))
          case .failure: failed()
          }
        } onCancellation: {
          picked(nil)
        }
    }
  }
#endif
