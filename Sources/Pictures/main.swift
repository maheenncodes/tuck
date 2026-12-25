import Foundation
import TuckApp

// Usage: Pictures FOLDER, or Pictures --icon FOLDER.iconset
// Opens no window and does not start the app.
let arguments = CommandLine.arguments
if arguments.count == 3, arguments[1] == "--icon" {
    try Logo.saveIconSet(to: URL(fileURLWithPath: arguments[2]))
} else {
    try ScreenPictures.save(to: URL(fileURLWithPath: arguments.count > 1 ? arguments[1] : "pictures"))
}
