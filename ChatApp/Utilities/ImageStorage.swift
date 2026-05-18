import Foundation

enum ImageStorageError: LocalizedError {
    case applicationSupportUnavailable

    var errorDescription: String? {
        switch self {
        case .applicationSupportUnavailable:
            return "無法存取本機儲存空間"
        }
    }
}

enum ImageStorage {
    private static let folderName = "ChatImages"

    static func saveImageData(_ data: Data) throws -> String {
        let relativePath = "\(UUID().uuidString).jpg"
        let url = try baseDirectoryURL().appendingPathComponent(relativePath)
        try data.write(to: url, options: [.atomic])
        return relativePath
    }

    static func deleteImage(at relativePath: String) throws {
        let url = try baseDirectoryURL().appendingPathComponent(relativePath)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    static func absolutePath(for relativePath: String) -> String {
        guard let baseDirectory = try? baseDirectoryURL() else {
            return ""
        }
        return baseDirectory.appendingPathComponent(relativePath).path
    }

    private static func baseDirectoryURL() throws -> URL {
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw ImageStorageError.applicationSupportUnavailable
        }

        let directory = appSupport.appending(path: folderName)
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }
}
