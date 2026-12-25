import Foundation

/// Files that only the user's account can read.
public enum PrivateFile {
    public static func write(_ data: Data, to file: URL) throws {
        let files = FileManager.default
        try files.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700])
        try data.write(to: file, options: .atomic)
        try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    }

    /// Keeps a file that cannot be used under another name, so that a new one does not replace it.
    public static func setAside(_ file: URL) throws {
        let name = file.deletingPathExtension().lastPathComponent
        let newName = "\(name)-unreadable-\(Int(Date().timeIntervalSince1970)).json"
        try FileManager.default.moveItem(at: file, to: file.deletingLastPathComponent().appendingPathComponent(newName))
    }
}
