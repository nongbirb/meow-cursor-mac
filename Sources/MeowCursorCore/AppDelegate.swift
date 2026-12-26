import Foundation
import AppKit
import SwiftUI

public final class MeowAppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var settings = AppSettings.load()
    private var cast: [String: Body] = [:]
    private var overlayStudio: MetalStudio?
    private var previewStudio: MetalStudio?
    private var voice: Voice?
    private var overlay: OverlayController?
    private var settingsWindow: NSWindow?
    private var settingsModel: SettingsModel?
    private var statusItem: NSStatusItem?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        // Keep app in menu bar without cluttering Dock until settings window opens
        NSApp.setActivationPolicy(.accessory)

        do {
            cast = try Body.loadCast()
            overlayStudio = try MetalStudio()
            previewStudio = try MetalStudio()
            voice = try Voice()
        } catch {
            let alert = NSAlert()
            alert.messageText = "Meow Cursor"
            alert.informativeText = "Could not initialize graphics or assets: \(error)"
            alert.runModal()
            NSApp.terminate(nil)
            return
        }

        let ov = OverlayController(cast: cast, settings: settings, studio: overlayStudio!, voice: voice!)
        ov.onToggleRequested = { [weak self] in
            guard let self = self else { return }
            self.settings.enabled.toggle()
            self.applySettings()
        }
        overlay = ov
        setupStatusBar()
        ov.start()

        let hidden = CommandLine.arguments.contains("--tray")
        if !hidden {
            showSettings()
        }
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    public func applicationWillTerminate(_ notification: Notification) {
        overlay?.stop()
        settings.save()
    }

    private func applySettings() {
        overlay?.apply(settings)
        settings.save()
        settingsModel?.updateFromExternal(settings)
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            let model = SettingsModel(
                settings: settings,
                cast: cast,
                studio: previewStudio!,
                onChanged: { [weak self] updated in
                    self?.settings = updated
                    self?.overlay?.apply(updated)
                    updated.save()
                },
                onAsk: { [weak self] wish in
                    self?.overlay?.ask(wish)
                }
            )
            settingsModel = model
            let hosting = NSHostingController(rootView: SettingsView(model: model))
            let win = NSWindow(contentViewController: hosting)
            win.title = "Meow Cursor"
            win.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            win.setContentSize(NSSize(width: 980, height: 670))
            win.center()
            win.isReleasedWhenClosed = false
            settingsWindow = win
        }
        settingsModel?.updateFromExternal(settings)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func setupStatusBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let iconURL = ResourceLoader.url(forResource: "AppIcon", withExtension: "png"),
           let img = NSImage(contentsOf: iconURL) {
            img.size = NSSize(width: 18, height: 18)
            item.button?.image = img
        } else {
            item.button?.title = "🐱"
        }
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    public func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let L = settings.L

        menu.addItem(makeItem(L("ตั้งค่า…", "Settings…"), checked: false) { [weak self] in self?.showSettings() })
        menu.addItem(makeItem(L("แสดงแมว", "Show the cat"), checked: settings.enabled) { [weak self] in
            self?.settings.enabled.toggle(); self?.applySettings()
        })
        menu.addItem(.separator())

        // Toys submenu
        let toysMenu = NSMenu()
        for t in ToyMeta.all {
            toysMenu.addItem(makeItem(L(t.th, t.en), checked: false) { [weak self] in self?.overlay?.ask(t.id) })
        }
        let toysRoot = NSMenuItem(title: L("ให้ของเล่น", "Give her a toy"), action: nil, keyEquivalent: "")
        toysRoot.submenu = toysMenu
        menu.addItem(toysRoot)

        if settings.character == "usagi" {
            menu.addItem(makeItem(L("เต้นอู้อูนานายะฮ่า!", "U-una-na dance!"), checked: false) { [weak self] in self?.overlay?.ask("dance") })
        }
        if settings.character == "ditto" {
            menu.addItem(makeItem(L("แปลงร่างเลย!", "Transform now!"), checked: false) { [weak self] in self?.overlay?.ask("transform") })
            menu.addItem(makeItem(L("กลับเป็นเมตามอน", "Back to Ditto"), checked: false) { [weak self] in self?.overlay?.ask("revert") })
        }

        menu.addItem(makeItem(L("เปิดเสียงแมว", "Sound"), checked: settings.sound) { [weak self] in
            self?.settings.sound.toggle(); self?.applySettings()
        })
        menu.addItem(.separator())

        menu.addItem(makeItem(L("จุดเลเซอร์แดง", "Red laser dot"), checked: settings.laser) { [weak self] in
            self?.settings.laser = true; self?.applySettings()
        })
        menu.addItem(makeItem(L("เมาส์ปกติ", "Normal arrow"), checked: !settings.laser) { [weak self] in
            self?.settings.laser = false; self?.applySettings()
        })
        menu.addItem(.separator())

        // Character submenu
        let charMenu = NSMenu()
        for ch in CharacterInfo.all {
            charMenu.addItem(makeItem(L(ch.th, ch.en), checked: ch.id == settings.character) { [weak self] in
                self?.settings.character = ch.id; self?.applySettings()
            })
        }
        let charRoot = NSMenuItem(title: L("เลือกตัวละคร", "Pick a character"), action: nil, keyEquivalent: "")
        charRoot.submenu = charMenu
        menu.addItem(charRoot)

        // Coat submenu
        let coatMenu = NSMenu()
        for c in Coat.presets {
            coatMenu.addItem(makeItem(L(c.th, c.en), checked: settings.isCat && c.id == settings.coat.id) { [weak self] in
                self?.settings.character = "cat"
                self?.settings.coat = c
                self?.applySettings()
            })
        }
        let coatRoot = NSMenuItem(title: L("เลือกแมว", "Pick a cat"), action: nil, keyEquivalent: "")
        coatRoot.submenu = coatMenu
        menu.addItem(coatRoot)

        menu.addItem(.separator())
        menu.addItem(makeItem(L("ปิดโปรแกรม", "Quit"), checked: false) {
            NSApp.terminate(nil)
        })
    }

    private func makeItem(_ title: String, checked: Bool, action: @escaping () -> Void) -> NSMenuItem {
        let item = ClosureMenuItem(title: title, handler: action)
        item.state = checked ? .on : .off
        return item
    }
}

private final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void
    init(title: String, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(invoke), keyEquivalent: "")
        self.target = self
    }
    required init(coder: NSCoder) { fatalError() }
    @objc private func invoke() { handler() }
}
