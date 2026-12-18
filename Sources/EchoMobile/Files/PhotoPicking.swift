#if os(iOS)
  import EchoFront
  import PhotosUI
  import SwiftUI

  /// The Photos picker, while Send Photos… has it up: photos and videos, as their originals, go to the Mac as files let
  /// go on its picture do, once the picker hands them over.
  struct PhotoPicking: ViewModifier {
    /// Whether it is up.
    let isPresented: Bool
    /// Receives what was picked; nil for nothing.
    let picked: (Dropped?) -> Void
    // What the picker chose, until it is handed on.
    @State private var chosen: [PhotosPickerItem] = []

    func body(content: Content) -> some View {
      content
        .photosPicker(
          isPresented: Binding(get: { isPresented }, set: { shown in if !shown, chosen.isEmpty { picked(nil) } }),
          selection: $chosen,
          maxSelectionCount: nil,
          selectionBehavior: .ordered,
          preferredItemEncoding: .current
        )
        .onChange(of: chosen) { _, items in
          guard !items.isEmpty else {
            return
          }
          chosen = []
          picked(.promised(name: Self.name(of: items), count: items.count) { await Self.handOver(items) })
        }
    }

    // The originals, each moved into one folder of Echo's own; none once the visit they were picked for ended, and
    // what came before it is let go.
    private static func handOver(_ items: [PhotosPickerItem]) async -> HandedOver? {
      var files: [URL] = []
      for item in items where !Task.isCancelled {
        if let photo = try? await item.loadTransferable(type: PickedPhoto.self) {
          files.append(photo.file)
        }
      }
      let handed = Task.isCancelled ? nil : await PickedCopy.handed(files)
      for file in files {
        try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
      }
      guard var handed else {
        return nil
      }
      handed.missed += items.count - files.count
      return handed
    }

    // What the card says it is getting while the picker hands them over, as it gives no names: how many.
    private static func name(of items: [PhotosPickerItem]) -> String {
      MobileWords.photos(items.count)
    }
  }
#endif
