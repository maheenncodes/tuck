import AppKit
import TuckApp

let app = NSApplication.shared
let controller = TuckController()
app.delegate = controller
app.setActivationPolicy(.accessory)  // A menu bar icon, but none in the Dock.
app.run()
