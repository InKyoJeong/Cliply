import AppKit
import ApplicationServices

/// Pastes a clip into the app that was frontmost before the popup opened.
///
/// Flow: write the clip to the pasteboard → hand focus back to the previous
/// app → synthesize ⌘V. Synthesizing key events needs the Accessibility
/// permission; without it we fall back to copy-only and ask for the permission.
@MainActor
enum PasteService {
    /// The app that was frontmost right before Cliply's popup took focus.
    private static var previousApp: NSRunningApplication?

    /// Call just before the popup activates Cliply.
    static func rememberFrontmostApp() {
        let front = NSWorkspace.shared.frontmostApplication
        if front?.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            previousApp = front
        }
    }

    /// Writes the clip and, if allowed, pastes it into the previous app.
    /// `closePopup` hides the panel before focus moves back.
    static func paste(_ item: ClipItem, closePopup: () -> Void) {
        ClipboardWriter.write(item)
        closePopup()

        guard isTrusted(prompt: true) else { return }   // copy-only fallback

        let target = previousApp
        if let target, !target.isTerminated {
            target.activate()
        } else {
            NSApp.hide(nil)
        }

        // Give the target app a moment to become key before sending ⌘V.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            sendCommandV()
        }
    }

    /// Whether Cliply may post synthetic key events. With `prompt`, macOS shows
    /// its "grant Accessibility access" dialog when it is not yet granted.
    @discardableResult
    static func isTrusted(prompt: Bool) -> Bool {
        let key = "AXTrustedCheckOptionPrompt" as CFString
        let options = [key: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    private static func sendCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let vKey: CGKeyCode = 9  // kVK_ANSI_V
        let down = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cgAnnotatedSessionEventTap)
        up?.post(tap: .cgAnnotatedSessionEventTap)
    }
}
