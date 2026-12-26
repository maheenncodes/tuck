// Draws the picture behind the icons in Tuck's installer window. Opens no window.
// make.sh runs this.
import AppKit
import SwiftUI

struct Background: View {
    let ink = Color(red: 0.09, green: 0.10, blue: 0.13)
    let blue = Color(red: 0.14, green: 0.34, blue: 0.91)
    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 0.90, green: 0.93, blue: 0.99)
            ForEach([170.0, 490.0], id: \.self) { x in
                RoundedRectangle(cornerRadius: 22).fill(.white).frame(width: 176, height: 184).position(x: x, y: 148)
            }
            Path { path in
                path.move(to: CGPoint(x: 284, y: 148))
                path.addLine(to: CGPoint(x: 376, y: 148))
                path.move(to: CGPoint(x: 362, y: 134))
                path.addLine(to: CGPoint(x: 376, y: 148))
                path.addLine(to: CGPoint(x: 362, y: 162))
            }
            .stroke(blue, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            Text("Blocked by macOS? Click **Open Anyway** in System Settings → Privacy & Security.")
                .font(.system(size: 13)).foregroundStyle(ink).position(x: 330, y: 288)
        }
        .frame(width: 660, height: 400)
    }
}

@MainActor func save(_ scale: CGFloat, _ name: String) throws {
    let renderer = ImageRenderer(content: Background().environment(\.colorScheme, .light))
    renderer.scale = scale
    let image = NSBitmapImageRep(cgImage: renderer.cgImage!)
    image.size = CGSize(width: 660, height: 400)
    try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1] + "/" + name))
}
@main enum Main {
    @MainActor static func main() throws {
        try save(1, "background.png")
        try save(2, "background@2x.png")
    }
}
