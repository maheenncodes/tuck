import AppKit
import SwiftUI
import TuckCore

/// Draws the frames of the demo from Tuck's real list and add window, with made-up data. Opens no window.
public enum Demo {
    static let link = "https://staging.example.com/dashboard"
    static let command = "ssh -J proxy deploy@server.example.com"
    private static let name = "Server login"

    /// Writes numbered pictures and a list of how long each one shows.
    public static func save(to folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = folder.appendingPathComponent("data")
        defer { try? FileManager.default.removeItem(at: data) }
        let library = Library(folder: data, secrets: MemorySecretStore())
        let settings = AppSettings(defaults: UserDefaults(suiteName: "tuck-demo")!)
        let lock = PasswordLock(settings: settings) { _, answer in answer(true) }
        try library.add(name: "Dashboard link", text: link, type: .link)
        try library.add(name: "Start proxy", text: "ssh -N -L 8080:localhost:80 proxy", type: .command)
        try library.add(name: "Test password", text: "made-up", type: .password)

        var list = ""
        var count = 0
        func frame(_ seconds: Double, _ scene: some View) throws {
            count += 1
            let file = String(format: "%03d.png", count)
            try draw(scene)!.write(to: folder.appendingPathComponent(file))
            list += "file '\(file)'\nduration \(seconds)\n"
        }
        func title(_ seconds: Double, _ lines: [String], shown: Int, logo: Bool = false) throws {
            try frame(seconds, Title(lines: lines, shown: shown, hasLogo: logo))
        }
        func tuckList(_ query: String = "", saved: UUID? = nil) -> AnyView {
            let model = ListModel(library: library)
            model.opened(pointer: .zero, query: query, highlight: saved)
            if let saved { model.markSaved(saved, thenClose: true) }
            let status = SystemStatus(mayPaste: true, startsAtLogin: false)
            return AnyView(ListView(model: model, settings: settings, status: status, turnOnPasting: {}))
        }
        func editor(_ typed: String) -> AnyView {
            let model = EditorModel(.copied, text: command, library: library, lock: lock)
            model.name = typed
            return AnyView(EditorView(model: model, save: {}, cancel: {}, delete: {}))
        }

        // The problem
        let question = ["Still digging through your notes", "for that one command?"]
        try title(1.1, question, shown: 1)
        try title(1.6, question, shown: 2)
        for line in 0..<OtherApp.commandLine {
            try frame(0.17, Scene(app: .notes(marked: line, isSelected: false), words: "Scroll…"))
        }
        try frame(0.6, Scene(app: .notes(marked: OtherApp.commandLine, isSelected: true), words: "Copy…"))
        try frame(0.6, Scene(app: .terminal(""), words: "Switch apps…"))
        try frame(0.6, Scene(app: .terminal(command), words: "Paste…"))
        let everyTime = ["Every.", "Single.", "Time."]
        try title(0.4, everyTime, shown: 1)
        try title(0.4, everyTime, shown: 2)
        try title(1.2, everyTime, shown: 3)

        // The answer
        let answer = ["Tuck it once.", "Paste it anywhere."]
        try title(1.0, answer, shown: 1, logo: true)
        try title(1.7, answer, shown: 2, logo: true)

        // Save a command
        let notes = OtherApp.notes(marked: OtherApp.commandLine, isSelected: true)
        try frame(1.5, Scene(app: notes, keys: ["⌘", "C"], words: "Copy it one last time"))
        try frame(1.1, Scene(app: notes, keys: ["⌘", "⇧", "S"], words: "Tuck it away", card: editor("")))
        for end in name.indices {
            try frame(0.07, Scene(app: notes, words: "Give it a name", card: editor(String(name[...end]))))
        }
        try frame(0.8, Scene(app: notes, keys: ["↩"], words: "Done", card: editor(name)))
        let item = try library.add(name: name, text: command, type: .command)
        try frame(1.4, Scene(app: notes, words: "Saved for good", card: tuckList(saved: item.id)))

        // Paste it in a terminal
        try frame(1.0, Scene(app: .terminal(""), words: "Next time you need it…"))
        try frame(1.2, Scene(app: .terminal(""), keys: ["⌘", "⇧", "V"], words: "Open Tuck", card: tuckList()))
        for query in ["s", "se", "ser"] {
            try frame(
                query == "ser" ? 0.7 : 0.2, Scene(app: .terminal(""), words: "Type a letter or two", card: tuckList(query)))
        }
        try frame(0.6, Scene(app: .terminal(""), keys: ["↩"], words: "Enter", card: tuckList("ser")))
        try frame(1.8, Scene(app: .terminal(command), words: "There it is. No digging."))

        // Not only commands
        try frame(1.2, Scene(app: .message(""), keys: ["⌘", "⇧", "V"], words: "Links too", card: tuckList("das")))
        try frame(1.0, Scene(app: .message(link), words: "Links too"))
        try frame(1.5, Scene(app: .signIn(""), keys: ["⌘", "⇧", "V"], words: "Private text stays hidden", card: tuckList("pass")))
        try frame(1.2, Scene(app: .signIn("•••••••"), words: "Private text stays hidden"))

        try frame(3.2, EndCard())
        list += String(format: "file '%03d.png'\n", count)  // ffmpeg needs the last one twice.
        try list.write(to: folder.appendingPathComponent("frames.txt"), atomically: true, encoding: .utf8)
    }

    private static func draw(_ view: some View) -> Data? {
        let host = NSHostingView(
            rootView: view.environment(\.colorScheme, .light).environment(\.drawsPicture, true)
                .environment(\.controlActiveState, .key).environment(\.displayScale, 3))
        host.appearance = NSAppearance(named: .aqua)
        host.frame.size = Scene.size
        // Never shown. It only makes the views draw three pixels for each point.
        let window = SharpWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        let sharpness = Int(window.backingScaleFactor)
        guard
            let image = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(Scene.size.width) * sharpness,
                pixelsHigh: Int(Scene.size.height) * sharpness, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return nil }
        image.size = Scene.size
        host.cacheDisplay(in: host.bounds, to: image)
        return image.representation(using: .png, properties: [:])
    }
}

private final class SharpWindow: NSWindow {
    override var backingScaleFactor: CGFloat { 3 }
}

private let blue = Color(red: 0.17, green: 0.37, blue: 0.93)
private let ink = Color(white: 0.13)

/// Big words on blue. Lines that are not shown yet keep their place.
private struct Title: View {
    let lines: [String]
    let shown: Int
    let hasLogo: Bool

    var body: some View {
        VStack(spacing: 6) {
            if hasLogo { Mark().padding(.bottom, 16) }
            ForEach(lines.indices, id: \.self) { Text(lines[$0]).opacity($0 < shown ? 1 : 0) }
        }
        .font(.system(size: 36, weight: .bold)).foregroundStyle(.white)
        .frame(width: Scene.size.width, height: Scene.size.height).background(blue)
    }
}

/// The app icon, with a white edge so that it stands out on blue.
private struct Mark: View {
    var body: some View {
        Image(nsImage: Logo.icon(104)).background(.white, in: RoundedRectangle(cornerRadius: 24).inset(by: 7))
    }
}

private struct EndCard: View {
    var body: some View {
        VStack(spacing: 0) {
            Mark()
            Text("Tuck").font(.system(size: 44, weight: .bold)).padding(.top, 8)
            Text("Your everyday text, one shortcut away.").font(.system(size: 20, weight: .medium)).padding(.top, 4)
            Keys(keys: ["⌘", "⇧", "V"]).foregroundStyle(ink).padding(.top, 24)
        }
        .foregroundStyle(.white)
        .frame(width: Scene.size.width, height: Scene.size.height).background(blue)
    }
}

private struct Keys: View {
    let keys: [String]
    var body: some View {
        HStack(spacing: 5) {
            ForEach(keys, id: \.self) { key in
                Text(key).font(.system(size: 16, weight: .medium)).frame(minWidth: 30, minHeight: 30)
                    .background(.white, in: RoundedRectangle(cornerRadius: 6))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.black.opacity(0.18)) }
            }
        }
    }
}

/// Another app, what is pressed, and Tuck on top.
private struct Scene: View {
    static let size = CGSize(width: 640, height: 450)

    let app: OtherApp
    var keys: [String] = []
    let words: String
    var card: AnyView?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(red: 0.90, green: 0.93, blue: 0.99)
            app.offset(x: 40, y: 28)
            if let card {
                card.fixedSize().compositingGroup().shadow(color: .black.opacity(0.22), radius: 9, y: 4)
                    .offset(x: app.cardPlace.x, y: app.cardPlace.y)
            }
            HStack(spacing: 12) {
                if !keys.isEmpty { Keys(keys: keys) }
                Text(words).font(.system(size: 18, weight: .semibold))
            }
            .foregroundStyle(ink).frame(width: Self.size.width, height: 52).offset(y: 394)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}

/// Made-up apps that Tuck is used with.
private enum OtherApp: View {
    case notes(marked: Int, isSelected: Bool)
    case terminal(String), message(String), signIn(String)

    static let commandLine = 6
    private static let lines = [
        "useful stuff!! do not delete", Demo.link, "ssh -N -L 8080:localhost:80 proxy", "buy milk",
        "git fetch --all --prune", "that docker thing??  docker compose up -d", Demo.command, "call the dentist",
    ]

    var cardPlace: CGPoint {
        switch self {
        case .notes: CGPoint(x: 210, y: 74)
        case .terminal: CGPoint(x: 78, y: 126)
        case .message: CGPoint(x: 190, y: 130)
        case .signIn: CGPoint(x: 130, y: 240)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                ForEach(0..<3, id: \.self) { _ in Circle().fill(.gray.opacity(0.45)).frame(width: 11, height: 11) }
                Text(title).font(.system(size: 13, weight: .semibold)).padding(.leading, 10)
            }
            .padding(.horizontal, 14).frame(height: 44)
            Rectangle().fill(.gray.opacity(0.25)).frame(height: 1)
            content.padding(20)
            Spacer(minLength: 0)
        }
        .foregroundStyle(isDark ? Color(white: 0.92) : ink)
        .frame(width: 560, height: 350, alignment: .topLeading)
        .background(isDark ? Color(red: 0.11, green: 0.12, blue: 0.15) : .white, in: RoundedRectangle(cornerRadius: 11))
        .overlay { RoundedRectangle(cornerRadius: 11).strokeBorder(.black.opacity(0.10)) }
    }

    private var isDark: Bool { if case .terminal = self { true } else { false } }
    private var title: String {
        switch self {
        case .notes: "My notes"
        case .terminal: "Terminal"
        case .message: "New message"
        case .signIn: "Sign in"
        }
    }

    @ViewBuilder private var content: some View {
        switch self {
        case .notes(let marked, let isSelected):
            VStack(alignment: .leading, spacing: 11) {
                ForEach(Self.lines.indices, id: \.self) { line in
                    Text(verbatim: Self.lines[line]).font(.system(size: 14, design: .monospaced))
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(
                            line != marked ? .clear : isSelected ? Color(red: 0.70, green: 0.84, blue: 1) : Color(white: 0.92))
                }
            }
        case .terminal(let typed):
            HStack(spacing: 0) {
                Text(verbatim: "~ % ").foregroundStyle(Color(red: 0.45, green: 0.85, blue: 0.55))
                Text(verbatim: typed)
                Rectangle().fill(Color(white: 0.85)).frame(width: 8, height: 17).padding(.leading, 1)
            }
            .font(.system(size: 14, design: .monospaced))
        case .message(let typed):
            HStack(spacing: 1) {
                Text(verbatim: "Here’s the dashboard: " + typed)
                caret
            }
            .font(.system(size: 14))
        case .signIn(let typed):
            VStack(alignment: .leading, spacing: 8) {
                Text("Email")
                field { Text(verbatim: "test.user@example.com") }
                Text("Password").padding(.top, 6)
                field { HStack(spacing: 1) { Text(typed); caret } }
            }
            .font(.system(size: 14)).padding(.leading, 70)
        }
    }
    private var caret: some View { Rectangle().fill(blue).frame(width: 2, height: 17) }
    private func field(@ViewBuilder _ text: () -> some View) -> some View {
        text().padding(.horizontal, 10).frame(width: 360, height: 32, alignment: .leading)
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color(white: 0.8)) }
    }
}
