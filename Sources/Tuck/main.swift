import AppKit
import TuckUI

let app = NSApplication.shared
let controller = AppController(outside: .real())
app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
