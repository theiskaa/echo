#if os(iOS)
  import UIKit

  extension HandedItem {
    /// An item the system lent Echo in a drop or a paste: its types, best first, the name its app gives it, and its
    /// file or its picture copied into Echo's folder as soon as the system hands it over, inside the call that hands
    /// it, as the system removes its own file once that returns.
    ///
    /// - Parameter provider: The system's item provider.
    /// - Returns: The item.
    nonisolated static func live(_ provider: NSItemProvider) -> HandedItem {
      // Unchecked: the provider is only asked to load, once, which it allows from any thread, and never changed.
      nonisolated(unsafe) let lent = provider
      return HandedItem(
        types: provider.registeredTypeIdentifiers,
        name: provider.suggestedName,
        loadsPicture: provider.canLoadObject(ofClass: UIImage.self)
      ) { choice, folder, name, copied in
        let progress =
          switch choice {
          case .file(let type):
            unsafe lent.loadFileRepresentation(forTypeIdentifier: type) { url, _ in
              copied(url.flatMap { copy($0, into: folder, named: name) })
            }
          case .picture:
            unsafe lent.loadObject(ofClass: UIImage.self) { image, _ in
              let png = (image as? UIImage)?
                .pngData()
              copied(png.flatMap { write($0, into: folder, named: name) })
            }
          }
        return { progress.cancel() }
      }
    }

    // Copies the file the system lent into the folder, under the name given or its own: where it was put.
    private nonisolated static func copy(_ file: URL, into folder: URL, named name: String?) -> URL? {
      let place = folder.appending(path: name ?? file.lastPathComponent, directoryHint: .notDirectory)
      return (try? FileManager.default.copyItem(at: file, to: place)) == nil ? nil : place
    }

    // Writes a picture's PNG into the folder, under the name given: where it was put.
    private nonisolated static func write(_ png: Data, into folder: URL, named name: String?) -> URL? {
      guard let name else {
        return nil
      }
      let place = folder.appending(path: name, directoryHint: .notDirectory)
      return (try? png.write(to: place, options: .withoutOverwriting)) == nil ? nil : place
    }
  }
#endif
