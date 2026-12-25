import AppKit
import SwiftUI
import TuckCore

/// What happens after a string is chosen.
extension AppController {
    func choose(_ item: SavedString) {
        let place = listPanel?.frame ?? anchor
        closeList()
        let text: String
        let secret = item.type == .password
        do { text = try library.text(of: item) } catch {
            return show("Nothing pasted. " + error.localizedDescription, near: place, for: 4)
        }
        // With no other app in front, the paste would go nowhere.
        guard outside.mayPaste(), Paster.canPaste(into: target?.processIdentifier) else {
            return copyOnly(text, secret, place)
        }
        waitForTarget(until: Date().addingTimeInterval(1)) { [weak self] ready in
            guard let self else { return }
            // If the user has moved to another app, pasting there would be a surprise.
            guard ready else { return self.copyOnly(text, secret, place) }
            self.paster.paste(text, secret: secret)
            self.show("Pasted \(item.name).", near: place)
        }
    }
    func copyOnly(_ text: String, _ secret: Bool, _ place: CGRect) {
        paster.copy(text, secret: secret)
        show(
            "Copied. Press ⌘V to paste."
                + (secret ? " This password stays on the clipboard until you copy something else." : ""),
            near: place, for: secret || !outside.mayPaste() ? 6 : 4, offerPasting: !outside.mayPaste())
    }

    /// Gives keyboard focus a moment to return to the app underneath.
    func waitForTarget(until limit: Date, _ done: @escaping (Bool) -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            guard let self else { return }
            let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
            if front == self.target?.processIdentifier { return done(true) }
            if Date() > limit { return done(false) }
            self.waitForTarget(until: limit, done)
        }
    }

    func show(_ text: String, near place: CGRect, for seconds: TimeInterval = 1.6, offerPasting: Bool = false) {
        closeMessage()
        let panel = CardPanel(takesKeys: false, resized: { _ in }) {
            MessageView(
                text: text,
                offer: offerPasting
                    ? { [weak self] in
                        self?.closeMessage()
                        self?.openSettings(turnOnPasting: true)
                    } : nil)
        }
        let size = panel.contentSize
        let spot = CGRect(
            x: place.minX, y: opensAbove ? place.minY - Placement.gap : place.maxY + Placement.gap, width: 0, height: 0)
        panel.setFrame(
            Placement.frame(size: size, anchor: spot, above: opensAbove, visible: visibleArea), display: true)
        panel.orderFrontRegardless()
        messagePanel = panel
        announce(text, from: panel)
        messageTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            self?.closeMessage()
        }
    }
    /// Tells VoiceOver users what sighted users can see.
    func announce(_ text: String, from panel: NSPanel?) {
        guard let panel else { return }
        NSAccessibility.post(
            element: panel, notification: .announcementRequested,
            userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
    func closeMessage() {
        messageTimer?.invalidate()
        messagePanel?.orderOut(nil)
        messagePanel = nil
    }
}
