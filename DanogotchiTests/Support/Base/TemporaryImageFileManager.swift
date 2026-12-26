import Foundation

final class TemporaryImageFileManager: FileManager {
    let root: URL
    var failsDirectoryLookup = false
    init(root: URL) { self.root = root; super.init() }
    override func url(for _: FileManager.SearchPathDirectory, in _: FileManager.SearchPathDomainMask,
                      appropriateFor _: URL?, create _: Bool) throws -> URL {
        if failsDirectoryLookup { throw CocoaError(.fileWriteOutOfSpace) }
        return root
    }
}
