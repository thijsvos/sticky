import AppKit
import SwiftUI
import HotKey

class AppDelegate: NSObject, NSApplicationDelegate {
    // The NoteStore is now a static property to ensure a single instance.
    static var noteStore = NoteStore()
    
    private var keyListener: GlobalKeyListener?
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var menu: NSMenu!
    private var soundOnMenuItem: NSMenuItem!
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // --- Data and Listener Setup ---
        Self.noteStore.load()
        keyListener = GlobalKeyListener(noteStore: Self.noteStore)
        keyListener?.startListening()
        
        // --- UI Setup ---
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "Sticky Notes")
            button.action = #selector(statusBarButtonClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        
        popover = NSPopover()
        popover.contentSize = NSSize(width: 350, height: 500)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: ContentView(noteStore: Self.noteStore))
        
        constructMenu()
        
        // --- HotKey Setup ---
        // Register default hotkey if not already set
        if UserDefaults.standard.object(forKey: "hotKeyKeyCode") == nil {
            UserDefaults.standard.set(Key.space.carbonKeyCode, forKey: "hotKeyKeyCode")
            let defaultModifiers: NSEvent.ModifierFlags = [.control, .option, .command]
            UserDefaults.standard.set(defaultModifiers.rawValue, forKey: "hotKeyModifiers")
        }
        setupHotKey()
    }
    
    func constructMenu() {
        menu = NSMenu()
        
        soundOnMenuItem = NSMenuItem(title: "Sound", action: #selector(toggleSound), keyEquivalent: "")
        soundOnMenuItem.state = UserDefaults.standard.bool(forKey: "soundOn") ? .on : .off
        menu.addItem(soundOnMenuItem)
        
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }
    
    @objc func toggleSound() {
        let soundOn = !UserDefaults.standard.bool(forKey: "soundOn")
        UserDefaults.standard.set(soundOn, forKey: "soundOn")
        soundOnMenuItem.state = soundOn ? .on : .off
    }
    
    @objc private func statusBarButtonClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            statusItem.menu = menu
            statusItem.button?.performClick(nil) // Shows the menu
            statusItem.menu = nil // Immediately remove the menu to re-enable left-clicks
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        if let button = statusItem.button {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
    
    private func setupHotKey() {
        let keyCode = UserDefaults.standard.integer(forKey: "hotKeyKeyCode")
        let modifiersRawValue = UserDefaults.standard.integer(forKey: "hotKeyModifiers")
        
        let key = Key(carbonKeyCode: UInt32(keyCode)) ?? .space
        let modifiers = NSEvent.ModifierFlags(rawValue: UInt(modifiersRawValue))
        
        hotKey = HotKey(key: key, modifiers: modifiers)
        hotKey?.keyDownHandler = { [weak self] in
            self?.togglePopover()
        }
    }
}
