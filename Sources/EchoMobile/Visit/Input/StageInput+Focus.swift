extension StageInput {
  // Tells the visit whether the stage wants the Mac's focus, as that changes: while controlling and taking the keys,
  // with no hardware keyboard attached, so the on-screen keyboard can follow the Mac's text fields.
  func askForFocus() {
    let wanted = controlling && takesKeys && !hardwareKeyboard
    guard wanted != focusWanted else {
      return
    }
    focusWanted = wanted
    events.focusWanted(wanted)
  }
}
