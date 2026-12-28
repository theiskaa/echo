#if os(iOS)
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  /// The text the on-screen keyboard reads, as it decides whether a held Delete repeats: it repeats only while its
  /// caret isn't at the text's start, and goes once otherwise.
  @MainActor
  struct StageTypingTests {
    // Kept here for the whole test, as the text input holds it weakly.
    private let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())

    // The text input the keyboard types into, over a visit to Studio shown in `mode`, its keyboard up.
    private func typing(_ mode: ViewerMode) -> StageTyping {
      pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
      pane.input.show(mode)
      pane.input.typing = true
      return StageTyping(pane: pane)
    }

    // Whether the keyboard finds its caret past the text's start, as it asks before repeating a held Delete.
    private func caretPastStart(_ typer: StageTyping) throws -> Bool {
      let selection = try #require(typer.selectedTextRange)
      return typer.compare(typer.beginningOfDocument, to: selection.start) == .orderedAscending
    }

    @Test("controlling, with nothing typed here, the keyboard finds text before its caret, so a held Delete repeats")
    func controllingHasTextBefore() throws {
      let typer = typing(.controlling)
      #expect(typer.hasText)
      #expect(try caretPastStart(typer))
      #expect(typer.position(from: typer.endOfDocument, offset: -1) != nil)
    }

    @Test("once what was typed here is all deleted, the keyboard still finds text before its caret on the Mac")
    func tailDeletedStillHasText() throws {
      let typer = typing(.controlling)
      typer.insertText("hi")
      typer.deleteBackward()
      typer.deleteBackward()
      #expect(pane.input.words.buffer.length == .zero)
      #expect(typer.hasText)
      #expect(try caretPastStart(typer))
    }

    @Test("while watching, the keyboard's text is only what waits here, and its caret is at the start")
    func watchingHasNoTextBefore() throws {
      let typer = typing(.watching)
      #expect(!typer.hasText)
      #expect(try !caretPastStart(typer))
    }

    @Test("the keyboard finds a stand-in for a dictation's last words, so it types no ten spaces there until they come")
    func standsInForLastWords() {
      let typer = typing(.controlling)
      #expect(typer.responds(to: #selector(getter: UITextInput.insertDictationResultPlaceholder)))
      #expect(typer.responds(to: #selector(UITextInput.removeDictationResultPlaceholder(_:willInsertResult:))))
    }

    @Test("an empty line starts and ends at its caret, so dictation types no space on either side of its words")
    func emptyLineEndsAtCaret() throws {
      let typer = typing(.controlling)
      pane.input.line = true
      let caret = try #require(typer.selectedTextRange).start
      for direction in [UITextStorageDirection.backward, .forward] {
        #expect(typer.tokenizer.isPosition(caret, atBoundary: .paragraph, inDirection: .storage(direction)))
      }
    }

    @Test("in Line, the keyboard's text is only the line, so a held Delete stops as the line empties")
    func lineHasOnlyTheLine() throws {
      let typer = typing(.controlling)
      pane.input.line = true
      #expect(!typer.hasText)
      #expect(try !caretPastStart(typer))
    }

    @Test("the keyboard reads the Mac's text before the text here as a space, as long as the offsets say")
    func readingBeforeTheStart() throws {
      let typer = typing(.controlling)
      typer.insertText("ab")
      let range = try #require(typer.textRange(from: typer.beginningOfDocument, to: typer.endOfDocument))
      let text = try #require(typer.text(in: range))
      #expect(text == " ab")
      #expect(typer.offset(from: typer.beginningOfDocument, to: typer.endOfDocument) == text.utf16.count)
    }
  }
#endif
