import Foundation
import Testing
import TuckCore

@Suite struct SettingsTests {
    @Test(
        "The steps match my version of macOS",
        arguments: [
            (14, 0, "Accessibility"), (26, 5, "Accessibility"),
            (27, 0, "Device Control and Data Access"), (27, 2, "Device Control and Data Access"),
            (27, 3, "System & App Protection Override"), (28, 0, "System & App Protection Override"),
        ])
    func steps(major: Int, minor: Int, permission: String) {
        let version = OperatingSystemVersion(majorVersion: major, minorVersion: minor, patchVersion: 1)
        #expect(PasteGuide(version).steps.contains { $0.contains(permission) })
    }

    @Test("A hidden reminder stays hidden")
    func reminder() {
        let lab = Lab()
        #expect(!lab.settings.hidesPasteHint)
        lab.settings.hidesPasteHint = true
        #expect(AppSettings(defaults: UserDefaults(suiteName: lab.name)!).hidesPasteHint)
    }

    @Test("My settings are remembered")
    func remembered() {
        let lab = Lab()
        #expect(lab.settings.openShortcut.label == "⌘⇧V" && lab.settings.saveShortcut.label == "⌘⇧S")
        lab.settings.openShortcut = Shortcut(keyCode: 9, modifiers: [.control, .option], key: "v")
        lab.settings.asksBeforePasswords = true
        lab.settings.welcomed = true
        let reopened = AppSettings(defaults: UserDefaults(suiteName: lab.name)!)
        #expect(reopened.openShortcut.label == "⌃⌥V" && reopened.asksBeforePasswords && reopened.welcomed)
    }

    @Test(
        "Shortcuts that would cause trouble are refused",
        arguments: [
            (Shortcut(keyCode: 9, modifiers: [], key: "V"), "Include"),
            (Shortcut(keyCode: 9, modifiers: .shift, key: "V"), "Include"),
            (Shortcut(keyCode: 9, modifiers: .command, key: "V"), "normal copy and paste"),
            (Shortcut(keyCode: 0, modifiers: .command, key: "A"), "inside other apps"),
            (.saveDefault, "already your other shortcut"),
        ])
    func refused(shortcut: Shortcut, reason: String) {
        #expect(shortcut.problem(other: .saveDefault)?.contains(reason) == true)
        #expect(Shortcut.openDefault.problem(other: .saveDefault) == nil)
    }
}
