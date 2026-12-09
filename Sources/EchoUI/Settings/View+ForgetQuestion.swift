import SwiftUI

extension View {
  /// Asks before the Mac Forget was pressed for is forgotten, with what forgetting it does; Forget sends the Mac's own
  /// event. On iOS it asks with an alert, which names the Mac and offers Cancel in any room: in a wide room the
  /// system's dialog there is a bubble that shows neither.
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
    let question = forgetting.wrappedValue?.forgetQuestion ?? ""
    let isAsking = Binding(get: { forgetting.wrappedValue != nil }, set: { if !$0 { forgetting.wrappedValue = nil } })
    @ViewBuilder func answers(_ mac: RememberedMac) -> some View {
      if let event = mac.forgetEvent {
        Button(forget, role: .destructive) { send(event) }
      }
    }
    func detail(_ mac: RememberedMac) -> some View {
      Text(mac.forgetDetail)
    }
    #if os(iOS)
      return alert(
        question,
        isPresented: isAsking,
        presenting: forgetting.wrappedValue,
        actions: answers,
        message: detail
      )
    #else
      return confirmationDialog(
        question,
        isPresented: isAsking,
        presenting: forgetting.wrappedValue,
        actions: answers,
        message: detail
      )
    #endif
  }
}
