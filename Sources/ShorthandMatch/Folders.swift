import Foundation

/// Something in a folder: its name, and whether it is a folder to go into.
public struct FolderItem: Sendable, Hashable {
    /// The name, as the file system spells it.
    public let name: String

    /// Whether it is a folder to go into; a file or a package, such as an app, is not.
    public let isFolder: Bool

    /// Makes an item.
    ///
    /// - Parameters:
    ///   - name: The name, as the file system spells it.
    ///   - isFolder: Whether it is a folder to go into.
    public init(name: String, isFolder: Bool) {
        self.name = name
        self.isFolder = isFolder
    }
}

/// What a folder holds, so a phrase can go one folder deeper per word, and tests can stand in for the disk.
public protocol Folders: Sendable {
    /// The visible items in a folder, in the order Finder sorts them.
    ///
    /// - Parameter path: The folder's path.
    /// - Returns: Its items, none when it is not a folder or can't be read.
    func items(in path: String) -> [FolderItem]
}

/// The folders on this Mac's disk.
public struct DiskFolders: Folders {
    /// Reads from the disk.
    public init() {}

    /// The visible items in a folder, in the order Finder sorts them, with packages such as apps as files.
    ///
    /// - Parameter path: The folder's path.
    /// - Returns: Its items, none when it is not a folder or can't be read.
    public func items(in path: String) -> [FolderItem] {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey]
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: URL(fileURLWithPath: path),
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        )) ?? []
        return contents.map { url in
            let values = try? url.resourceValues(forKeys: Set(keys))
            return FolderItem(
                name: url.lastPathComponent,
                isFolder: values?.isDirectory == true && values?.isPackage != true
            )
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
