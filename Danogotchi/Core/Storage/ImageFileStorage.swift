import Foundation

public final class ImageFileStorage {
    private let directoryName: String
    private let fileManager: FileManager

    public init(directoryName: String, fileManager: FileManager = .default) {
        self.directoryName = directoryName
        self.fileManager = fileManager
    }

    /// 디렉토리 생성 후 파일 저장, 저장된 URL 반환
    @discardableResult
    public func save(_ data: Data, fileName: String) throws -> URL {
        let directory = try makeDirectoryIfNeeded()
        var fileURL = directory.appendingPathComponent(fileName)

        try data.write(to: fileURL, options: .atomic)

        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? fileURL.setResourceValues(values)

        return fileURL
    }

    /// 파일이 존재할 때만 URL 반환
    public func existingFileURL(fileName: String) -> URL? {
        guard let directory = try? makeDirectoryIfNeeded() else { return nil }
        let fileURL = directory.appendingPathComponent(fileName)
        return fileManager.fileExists(atPath: fileURL.path) ? fileURL : nil
    }

    /// 지정한 파일 외 전부 삭제
    public func removeAllExcept(fileName: String) {
        guard let directory = try? makeDirectoryIfNeeded(),
              let contents = try? fileManager.contentsOfDirectory(
                  at: directory,
                  includingPropertiesForKeys: nil
              ) else { return }

        for fileURL in contents where fileURL.lastPathComponent != fileName {
            try? fileManager.removeItem(at: fileURL)
        }
    }

    private func makeDirectoryIfNeeded() throws -> URL {
        let base = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = base.appendingPathComponent(directoryName, isDirectory: true)

        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }
}
