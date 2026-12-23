import AppKit
import SwiftUI
import TuckCore

/// Settings, first launch and the permission for one-step pasting.
extension AppController {
    /// `turnOnPasting` opens the steps for it straight away, for the links in the dropdown and the message.
    func openSettings(turnOnPasting: Bool = false) {
        if turnOnPasting || settingsWindow?.isVisible != true {
            pasteSetup.step = turnOnPasting ? .choose : .copy
            stopWaiting(settingsWindow)
        }
        closeList()
        if settingsWindow == nil {
            settingsWindow = makeWindow(title: "Tuck Settings", showsTitle: true) {
                SettingsView(
                    settings: settings, status: status, setup: pasteSetup,
                    askToPaste: { [weak self] in self.map { $0.askToPaste($0.pasteSetup, $0.settingsWindow) } },
                    openSystemSettings: outside.openPasteSettings,
                    cancelPasting: { [weak self] in
                        self?.pasteSetup.step = .copy
                        self?.stopWaiting(self?.settingsWindow)
                    },
                    flipLogin: { [weak self] in self?.flipLogin() },
                    recording: { [weak self] on in
                        guard let self else { return }
                        if on {
                            self.shortcuts?.removeAll()
                        } else {
                            self.registerShortcuts(open: self.settings.openShortcut, save: self.settings.saveShortcut)
                        }
                    })
            }
        }
        bringForward(settingsWindow!)
    }

    func openWelcome() {
        welcome.step = .choose
        do {  // Made again each time, because what it says depends on whether anything is saved yet.
            welcomeWindow?.delegate = nil
            welcomeWindow?.orderOut(nil)
            welcomeWindow = makeWindow(title: "Welcome", showsTitle: false) {
                WelcomeView(
                    model: welcome, settings: settings, status: status,
                    allow: { [weak self] in self.map { $0.askToPaste($0.welcome, $0.welcomeWindow) } },
                    openSystemSettings: outside.openPasteSettings,
                    done: library.items.isEmpty ? nil : { [weak self] in self?.welcomeWindow?.close() },
                    addFirst: { [weak self] in
                        self?.welcomeWindow?.close()
                        if self?.returnToOpenEditor() == false { self?.openEditor(.add) }
                    })
            }
            welcomeWindow?.delegate = self
        }
        bringForward(welcomeWindow!)
    }
    /// Asks macOS. The window the user is in stays on top, on whichever desktop System Settings opens.
    func askToPaste(_ setup: PasteSetup, _ window: NSWindow?) {
        setup.step = .waiting
        if let window {
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            window.level = .floating
            // Once the steps are laid out: the top right corner, clear of System Settings.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                guard let area = (window.screen ?? NSScreen.main)?.visibleFrame else { return }
                var frame = window.frame
                frame.origin = CGPoint(x: area.maxX - frame.width - 16, y: area.maxY - frame.height - 16)
                window.setFrame(frame, display: true, animate: true)
            }
        }
        outside.askForPastePermission()
    }
    func stopWaiting(_ window: NSWindow?) {
        window?.level = .normal
        window?.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    }
    /// Closing the window by any route counts as done, so it does not come back at every launch.
    public func windowWillClose(_ note: Notification) { settings.welcomed = true }

    func bringForward(_ window: NSWindow) {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        watchStatus()
    }

    func flipLogin() {
        status.loginProblem = nil
        do { try outside.setStartsAtLogin(!outside.startsAtLogin()) } catch {
            status.loginProblem = "macOS did not allow that: \(error.localizedDescription)"
        }
        refreshStatus()
    }
}
