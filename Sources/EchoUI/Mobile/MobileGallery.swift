#if DEBUG
  import SwiftUI

  /// One of the iPad's sample states by its name, drawn as the window draws it, with a stand-in for the Mac's picture.
  /// A debug build launched to show a state draws this in place of the app, so every state can be looked at on a
  /// device with no Mac to open. Nothing it shows can be changed: what the person does goes nowhere.
  public struct MobileGallery: View {
    let name: String

    /// The names of the samples it can show.
    static var names: [String] {
      PreviewStates.mobileMains.map(\.name)
    }

    /// Creates the gallery.
    ///
    /// - Parameter name: The name of the sample to show.
    public init(name: String) {
      self.name = name
    }

    /// The view's content.
    public var body: some View {
      if let sample = PreviewStates.mobileMains.first(where: { $0.name == name }) {
        MobileMainView(state: sample.state) { _ in
        } picture: {
          PreviewStates.wallpaper
        }
      } else {
        Text(verbatim: "No sample is named \(name). The samples: \(Self.names.joined(separator: ", ")).")
          .font(Typography.body)
          .foregroundStyle(.secondary)
          .padding(Spacing.xl)
      }
    }
  }

  #Preview("Watching") {
    MobileGallery(name: "watching")
      .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
  }

  #Preview("A name no sample has, dark") {
    MobileGallery(name: "nothing")
      .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
      .preferredColorScheme(.dark)
  }
#endif
