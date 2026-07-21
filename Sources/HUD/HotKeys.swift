import AppKit
import Carbon.HIToolbox
import Foundation

/// A parsed hotkey: Carbon key code + modifiers for registration, plus the
/// AppKit equivalents for showing the shortcut in the status bar menu.
struct HotKeySpec {
    let keyCode: UInt32
    let carbonModifiers: UInt32
    let keyEquivalent: String
    let menuModifiers: NSEvent.ModifierFlags

    static let fallback = HotKeySpec(
        keyCode: UInt32(kVK_ANSI_8),
        carbonModifiers: UInt32(cmdKey | shiftKey),
        keyEquivalent: "8",
        menuModifiers: [.command, .shift]
    )

    /// Parses strings like "cmd+`", "cmd+shift+8", or "ctrl+alt+h".
    /// The last component is the key; everything before it is a modifier.
    static func parse(_ string: String) -> HotKeySpec? {
        let parts = string.lowercased().split(separator: "+").map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        guard let keyName = parts.last, !keyName.isEmpty else { return nil }

        var carbonModifiers: UInt32 = 0
        var menuModifiers: NSEvent.ModifierFlags = []
        for modifier in parts.dropLast() {
            switch modifier {
            case "cmd", "command", "⌘":
                carbonModifiers |= UInt32(cmdKey)
                menuModifiers.insert(.command)
            case "shift", "⇧":
                carbonModifiers |= UInt32(shiftKey)
                menuModifiers.insert(.shift)
            case "alt", "option", "opt", "⌥":
                carbonModifiers |= UInt32(optionKey)
                menuModifiers.insert(.option)
            case "ctrl", "control", "⌃":
                carbonModifiers |= UInt32(controlKey)
                menuModifiers.insert(.control)
            default:
                return nil
            }
        }

        // A global hotkey with no modifiers would swallow the key everywhere.
        guard carbonModifiers != 0, let keyCode = keyCodes[keyName] else { return nil }
        return HotKeySpec(
            keyCode: keyCode,
            carbonModifiers: carbonModifiers,
            keyEquivalent: keyName.count == 1 ? keyName : "",
            menuModifiers: menuModifiers
        )
    }

    private static let keyCodes: [String: UInt32] = {
        var codes: [String: UInt32] = [
            "a": UInt32(kVK_ANSI_A), "b": UInt32(kVK_ANSI_B), "c": UInt32(kVK_ANSI_C),
            "d": UInt32(kVK_ANSI_D), "e": UInt32(kVK_ANSI_E), "f": UInt32(kVK_ANSI_F),
            "g": UInt32(kVK_ANSI_G), "h": UInt32(kVK_ANSI_H), "i": UInt32(kVK_ANSI_I),
            "j": UInt32(kVK_ANSI_J), "k": UInt32(kVK_ANSI_K), "l": UInt32(kVK_ANSI_L),
            "m": UInt32(kVK_ANSI_M), "n": UInt32(kVK_ANSI_N), "o": UInt32(kVK_ANSI_O),
            "p": UInt32(kVK_ANSI_P), "q": UInt32(kVK_ANSI_Q), "r": UInt32(kVK_ANSI_R),
            "s": UInt32(kVK_ANSI_S), "t": UInt32(kVK_ANSI_T), "u": UInt32(kVK_ANSI_U),
            "v": UInt32(kVK_ANSI_V), "w": UInt32(kVK_ANSI_W), "x": UInt32(kVK_ANSI_X),
            "y": UInt32(kVK_ANSI_Y), "z": UInt32(kVK_ANSI_Z),
            "0": UInt32(kVK_ANSI_0), "1": UInt32(kVK_ANSI_1), "2": UInt32(kVK_ANSI_2),
            "3": UInt32(kVK_ANSI_3), "4": UInt32(kVK_ANSI_4), "5": UInt32(kVK_ANSI_5),
            "6": UInt32(kVK_ANSI_6), "7": UInt32(kVK_ANSI_7), "8": UInt32(kVK_ANSI_8),
            "9": UInt32(kVK_ANSI_9),
            "`": UInt32(kVK_ANSI_Grave), "-": UInt32(kVK_ANSI_Minus),
            "=": UInt32(kVK_ANSI_Equal), "[": UInt32(kVK_ANSI_LeftBracket),
            "]": UInt32(kVK_ANSI_RightBracket), "\\": UInt32(kVK_ANSI_Backslash),
            ";": UInt32(kVK_ANSI_Semicolon), "'": UInt32(kVK_ANSI_Quote),
            ",": UInt32(kVK_ANSI_Comma), ".": UInt32(kVK_ANSI_Period),
            "/": UInt32(kVK_ANSI_Slash),
            "space": UInt32(kVK_Space), "tab": UInt32(kVK_Tab),
            "return": UInt32(kVK_Return), "enter": UInt32(kVK_Return),
        ]
        for (offset, code) in [
            kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6,
            kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12,
        ].enumerated() {
            codes["f\(offset + 1)"] = UInt32(code)
        }
        return codes
    }()
}

/// Registers a system-wide hotkey via the Carbon RegisterEventHotKey API,
/// which works without Accessibility permissions.
final class HotKeys {
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let onPress: () -> Void

    init(spec: HotKeySpec, onPress: @escaping () -> Void) {
        self.onPress = onPress
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData -> OSStatus in
            guard let userData else { return noErr }
            let hotKeys = Unmanaged<HotKeys>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async { hotKeys.onPress() }
            return noErr
        }, 1, &eventType, selfPointer, &handler)

        RegisterEventHotKey(
            spec.keyCode, spec.carbonModifiers,
            EventHotKeyID(signature: OSType(0x48_55_44_4B), id: 1), // "HUDK"
            GetApplicationEventTarget(), 0, &ref
        )
    }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        if let handler { RemoveEventHandler(handler) }
    }
}

/// Captures the plain Escape key system-wide for as long as the instance is
/// alive. Created when the HUD shows and released when it hides, so Escape
/// reaches other apps normally whenever the HUD is not on screen.
final class EscapeHotKey {
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let onPress: () -> Void

    init(onPress: @escaping () -> Void) {
        self.onPress = onPress
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData -> OSStatus in
            guard let userData else { return noErr }
            let escapeKey = Unmanaged<EscapeHotKey>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async { escapeKey.onPress() }
            return noErr
        }, 1, &eventType, selfPointer, &handler)
        RegisterEventHotKey(
            UInt32(kVK_Escape), 0,
            EventHotKeyID(signature: OSType(0x48_55_44_45), id: 1), // "HUDE"
            GetApplicationEventTarget(), 0, &ref
        )
    }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        if let handler { RemoveEventHandler(handler) }
    }
}
