import SwiftUI

extension View {
  /// Asks before the Mac Forget was pressed for is forgotten, with what forgetting it does; Forget sends the Mac's own
  /// event.
  ///
  /// - Parameters:
  ///   - forgetting: The Mac Forget was pressed for, while its question is up.
  ///   - forget: "Forget".
  ///   - send: Receives the Mac's Forget event once the person confirms.
  /// - Returns: The view, asking while a Mac is being forgotten.
  func forgetQuestion(
    _ forgetting: Binding<RememberedMac?>,
    forget: String,
    send: @escaping (SettingsEvent) -> Void
  ) -> some View {
    confirmationDialog(
      forgetting.wrappedValue?.forgetQuestion ?? "",
      isPresented: Binding(get: { forgetting.wrappedValue != nil }, set: { if !$0 { forgetting.wrappedValue = nil } }),
      presenting: forgetting.wrappedValue
    ) { mac in
      if let event = mac.forgetEvent {
        Button(forget, role: .destructive) { send(event) }
      }
    } message: { mac in
      Text(mac.forgetDetail)
    }
  }
}
