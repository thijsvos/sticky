import Foundation
import AppKit
import Accessibility

class GlobalKeyListener {
    private var shiftPressTimestamps: [TimeInterval] = []
    private let triplePressTimeThreshold: TimeInterval = 1.0 // 1 second
    private let noteStore: NoteStore
    private var eventMonitor: Any?

    init(noteStore: NoteStore) {
        self.noteStore = noteStore
    }

    func startListening() {
        checkAccessibilityPermissions()

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyUp, .flagsChanged]) { [weak self] event in
            guard let self = self else { return }
            
            if event.keyCode == 56 || event.keyCode == 60 {
                if !event.modifierFlags.contains(.shift) {
                    self.handleShiftPress()
                }
            }
        }
    }
    
    func stopListening() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    private func handleShiftPress() {
        let now = Date.timeIntervalSinceReferenceDate
        shiftPressTimestamps.append(now)
        
        shiftPressTimestamps = shiftPressTimestamps.filter { now - $0 < triplePressTimeThreshold }

        if shiftPressTimestamps.count >= 3 {
            print("Triple SHIFT detected!")
            captureSelectedTextWithClipboard()
            shiftPressTimestamps.removeAll()
        }
    }

    private func checkAccessibilityPermissions() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let isAccessibilityEnabled = AXIsProcessTrustedWithOptions(options)

        if !isAccessibilityEnabled {
            print("Accessibility permissions are not granted. Please grant them in System Settings.")
            let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
            NSWorkspace.shared.open(url)
        }
    }

    private func captureSelectedTextWithClipboard() {
        let pasteboard = NSPasteboard.general
        let originalContent = pasteboard.string(forType: .string)

        // Simulate Cmd+C
        let source = CGEventSource(stateID: .hidSystemState)
        let cmdC_down = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: true)
        cmdC_down?.flags = .maskCommand
        let cmdC_up = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: false)
        cmdC_up?.flags = .maskCommand

        cmdC_down?.post(tap: .cghidEventTap)
        cmdC_up?.post(tap: .cghidEventTap)

        // Give the system a moment to update the clipboard
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let capturedText = pasteboard.string(forType: .string), !capturedText.isEmpty {
                print("Successfully captured text via clipboard: \(capturedText)")
                self.noteStore.addNote(content: capturedText)
                if UserDefaults.standard.bool(forKey: "soundOn") {
                    NSSound(named: "Tink")?.play()
                }
            } else {
                print("Could not get text from clipboard or it was empty.")
            }

            // Restore the original clipboard content
            if let original = originalContent {
                pasteboard.clearContents()
                pasteboard.setString(original, forType: .string)
            }
        }
    }
}
