import AppKit
import XCTest
@testable import MacWubi

final class KeyboardLayoutTranslatorTests: XCTestCase {
    func testCandidateShortcutsFollowTranslatedCharactersInsteadOfUSKeyPositions() throws {
        let layout = StubKeyboardSnapshot(identifier: "remapped", values: [
            12: .character("'"), 6: .character(";"), 39: .deadKey, 41: .character("s")
        ])
        let router = InputControllerEventRouter(
            layoutTranslator: KeyboardLayoutTranslator(systemSnapshotProvider: { layout })
        )
        var settings = InputSettings.newInstallDefault
        settings.keyBindings.keyboardLayout = .followSystem
        settings.candidate2And3ShortcutsEnabled = true
        func mapped(_ key: UInt16, flags: NSEvent.ModifierFlags = []) throws -> InputEvent? {
            let event = try XCTUnwrap(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 1,
                windowNumber: 0, context: nil, characters: "x", charactersIgnoringModifiers: "x",
                isARepeat: false, keyCode: key
            ))
            return router.route(event, settingsSnapshot: SettingsSnapshot(generation: 1, settings: settings),
                                isComposing: true).coreEvent
        }
        XCTAssertEqual(try mapped(12), .select(3))
        XCTAssertEqual(try mapped(6), .select(2))
        XCTAssertEqual(try mapped(39), .passThrough)
        XCTAssertEqual(try mapped(41), .letter("s"))
        XCTAssertEqual(try mapped(12, flags: .command), .passThrough)
        settings.candidate2And3ShortcutsEnabled = false
        XCTAssertEqual(try mapped(12), .text("'"))
        settings.keyBindings.keyboardLayout = .us
        settings.candidate2And3ShortcutsEnabled = true
        XCTAssertEqual(try mapped(12), .letter("q"))
        XCTAssertEqual(try mapped(39), .select(3))
    }

    func testFixedANSIUSIgnoresActiveQwertyAndDvorakLayouts() {
        let provider = SwitchingKeyboardSnapshotProvider([
            StubKeyboardSnapshot(identifier: "qwerty", values: [12: .character("q")]),
            StubKeyboardSnapshot(identifier: "dvorak", values: [12: .character("'")])
        ])
        let translator = KeyboardLayoutTranslator(systemSnapshotProvider: provider.snapshot)

        XCTAssertEqual(translator.character(keyCode: 12, modifiers: [], layout: .us), "q")
        XCTAssertEqual(translator.character(keyCode: 12, modifiers: [.shift], layout: .us), "Q")
        XCTAssertEqual(provider.snapshotCount, 0)
    }

    func testFollowSystemUsesOneImmutableSnapshotPerEvent() {
        let provider = SwitchingKeyboardSnapshotProvider([
            StubKeyboardSnapshot(identifier: "qwerty", values: [12: .character("q")]),
            StubKeyboardSnapshot(identifier: "dvorak", values: [12: .character("'")])
        ])
        let translator = KeyboardLayoutTranslator(systemSnapshotProvider: provider.snapshot)

        XCTAssertEqual(translator.character(keyCode: 12, modifiers: [],
                                            layout: .followSystem), "q")
        XCTAssertEqual(provider.snapshotCount, 1)
        XCTAssertEqual(translator.character(keyCode: 12, modifiers: [],
                                            layout: .followSystem), "'")
        XCTAssertEqual(provider.snapshotCount, 2)
    }

    func testDeadKeyNilMultiScalarAndNonASCIITranslationsFailClosed() {
        let snapshots = [
            StubKeyboardSnapshot(identifier: "dead", values: [14: .deadKey]),
            StubKeyboardSnapshot(identifier: "missing", values: [:]),
            StubKeyboardSnapshot(identifier: "multi", values: [14: .character("ab")]),
            StubKeyboardSnapshot(identifier: "unicode", values: [14: .character("é")])
        ]
        let provider = SwitchingKeyboardSnapshotProvider(snapshots)
        let translator = KeyboardLayoutTranslator(systemSnapshotProvider: provider.snapshot)

        for _ in snapshots {
            XCTAssertNil(translator.character(keyCode: 14, modifiers: [],
                                              layout: .followSystem))
        }
        XCTAssertNil(KeyboardLayoutTranslator(systemSnapshotProvider: { nil })
            .character(keyCode: 14, modifiers: [], layout: .followSystem))
    }

    func testFixedANSIUSMapsDocumentedLettersDigitsPunctuationAndRejectsUnknownKeys() {
        let translator = KeyboardLayoutTranslator(systemSnapshotProvider: { nil })
        XCTAssertEqual(translator.character(keyCode: 0, modifiers: [], layout: .us), "a")
        XCTAssertEqual(translator.character(keyCode: 18, modifiers: [.shift], layout: .us), "!")
        XCTAssertEqual(translator.character(keyCode: 43, modifiers: [], layout: .us), ",")
        XCTAssertEqual(translator.character(keyCode: 43, modifiers: [.shift], layout: .us), "<")
        XCTAssertNil(translator.character(keyCode: UInt16.max, modifiers: [], layout: .us))
    }
}

private struct StubKeyboardSnapshot: KeyboardLayoutSnapshot {
    let identifier: String
    let values: [UInt16: KeyboardLayoutTranslation]

    func translate(keyCode: UInt16,
                   modifiers: NSEvent.ModifierFlags) -> KeyboardLayoutTranslation {
        values[keyCode] ?? .unavailable
    }
}

private final class SwitchingKeyboardSnapshotProvider {
    private var snapshots: [StubKeyboardSnapshot]
    private(set) var snapshotCount = 0

    init(_ snapshots: [StubKeyboardSnapshot]) { self.snapshots = snapshots }

    func snapshot() -> (any KeyboardLayoutSnapshot)? {
        snapshotCount += 1
        guard !snapshots.isEmpty else { return nil }
        return snapshots.removeFirst()
    }
}
