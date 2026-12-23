import Foundation
// Draws every screen with made-up data to image files. Usage: Pictures FOLDER, or Pictures --icon FOLDER.iconset
// No window is ever created and the app itself is not started, so nothing appears on screen.
import TuckUI

let args = CommandLine.arguments
if args.count == 3, args[1] == "--icon" {
    try Logo.saveIconSet(to: URL(fileURLWithPath: args[2]))
} else {
    try ScreenPictures.save(to: URL(fileURLWithPath: args.count > 1 ? args[1] : "pictures"))
}
