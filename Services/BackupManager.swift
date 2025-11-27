//
//  BackupManager.swift
//  Anki
//
//  Handles backup export and import using zip files
//

import Foundation
import SwiftUI
import SwiftData
import UniformTypeIdentifiers
// import SSZipArchive // Temporarily disabled - add SSZipArchive package to enable backup functionality

// MARK: - Backup Manager

@MainActor
class BackupManager: ObservableObject {
    
    static let shared = BackupManager()
    
    @Published var isExporting = false
    @Published var isImporting = false
    @Published var lastBackupDate: Date?
    @Published var exportProgress: Double = 0
    
    private let fileManager = FileManager.default
    private let backupFileExtension = "ankibackup"
    
    private init() {
        loadLastBackupDate()
    }
    
    // MARK: - Export

    func createBackup(modelContext: ModelContext) async throws -> URL {
        // TODO: Requires SSZipArchive package - currently disabled
        throw BackupError.zipCreationFailed
        /*
        isExporting = true
        exportProgress = 0

        defer {
            isExporting = false
            exportProgress = 0
        }

        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fileManager.createDirectory(at: tempDir, withIntermediateDirectories: true)

        exportProgress = 0.1

        // Copy SQLite database
        let storeURL = getStoreURL()
        if fileManager.fileExists(atPath: storeURL.path) {
            let dbDestination = tempDir.appendingPathComponent("database.sqlite")
            try fileManager.copyItem(at: storeURL, to: dbDestination)

            // Also copy WAL and SHM files if they exist
            let walURL = storeURL.appendingPathExtension("wal")
            let shmURL = storeURL.appendingPathExtension("shm")

            if fileManager.fileExists(atPath: walURL.path) {
                try fileManager.copyItem(at: walURL, to: tempDir.appendingPathComponent("database.sqlite-wal"))
            }
            if fileManager.fileExists(atPath: shmURL.path) {
                try fileManager.copyItem(at: shmURL, to: tempDir.appendingPathComponent("database.sqlite-shm"))
            }
        }

        exportProgress = 0.4

        // Copy media folder
        let mediaDir = ImageManager.shared.mediaDirectory
        if fileManager.fileExists(atPath: mediaDir.path) {
            let mediaDestination = tempDir.appendingPathComponent("CardMedia")
            try fileManager.copyItem(at: mediaDir, to: mediaDestination)
        }

        exportProgress = 0.7

        // Create metadata
        let metadata = BackupMetadata(
            createdAt: Date(),
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
            cardCount: try await getCardCount(modelContext: modelContext),
            deckCount: try await getDeckCount(modelContext: modelContext)
        )

        let metadataData = try JSONEncoder().encode(metadata)
        try metadataData.write(to: tempDir.appendingPathComponent("metadata.json"))

        exportProgress = 0.8

        // Create zip file
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let timestamp = dateFormatter.string(from: Date())
        let zipFilename = "AnkiBackup_\(timestamp).\(backupFileExtension)"
        let zipURL = fileManager.temporaryDirectory.appendingPathComponent(zipFilename)

        // Remove existing file if present
        if fileManager.fileExists(atPath: zipURL.path) {
            try fileManager.removeItem(at: zipURL)
        }

        // Create zip
        let success = SSZipArchive.createZipFile(
            atPath: zipURL.path,
            withContentsOfDirectory: tempDir.path
        )

        guard success else {
            throw BackupError.zipCreationFailed
        }

        exportProgress = 0.95

        // Cleanup temp directory
        try? fileManager.removeItem(at: tempDir)

        // Update last backup date
        lastBackupDate = Date()
        saveLastBackupDate()

        exportProgress = 1.0

        return zipURL
        */
    }
    
    // MARK: - Import

    func restoreBackup(from url: URL, modelContext: ModelContext) async throws {
        // TODO: Requires SSZipArchive package - currently disabled
        throw BackupError.unzipFailed
        /*
        isImporting = true

        defer {
            isImporting = false
        }

        // Create temp directory for extraction
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fileManager.createDirectory(at: tempDir, withIntermediateDirectories: true)

        defer {
            try? fileManager.removeItem(at: tempDir)
        }

        // Unzip backup
        let success = SSZipArchive.unzipFile(
            atPath: url.path,
            toDestination: tempDir.path
        )

        guard success else {
            throw BackupError.unzipFailed
        }

        // Validate backup
        let metadataURL = tempDir.appendingPathComponent("metadata.json")
        guard fileManager.fileExists(atPath: metadataURL.path) else {
            throw BackupError.invalidBackup
        }

        // Read metadata
        let metadataData = try Data(contentsOf: metadataURL)
        let _ = try JSONDecoder().decode(BackupMetadata.self, from: metadataData)

        // Restore database
        let backupDBURL = tempDir.appendingPathComponent("database.sqlite")
        if fileManager.fileExists(atPath: backupDBURL.path) {
            let storeURL = getStoreURL()

            // Remove existing database files
            try? fileManager.removeItem(at: storeURL)
            try? fileManager.removeItem(at: storeURL.appendingPathExtension("wal"))
            try? fileManager.removeItem(at: storeURL.appendingPathExtension("shm"))

            // Copy backup database
            try fileManager.copyItem(at: backupDBURL, to: storeURL)

            // Copy WAL/SHM if present
            let backupWAL = tempDir.appendingPathComponent("database.sqlite-wal")
            let backupSHM = tempDir.appendingPathComponent("database.sqlite-shm")

            if fileManager.fileExists(atPath: backupWAL.path) {
                try fileManager.copyItem(at: backupWAL, to: storeURL.appendingPathExtension("wal"))
            }
            if fileManager.fileExists(atPath: backupSHM.path) {
                try fileManager.copyItem(at: backupSHM, to: storeURL.appendingPathExtension("shm"))
            }
        }

        // Restore media
        let backupMediaURL = tempDir.appendingPathComponent("CardMedia")
        if fileManager.fileExists(atPath: backupMediaURL.path) {
            let mediaDir = ImageManager.shared.mediaDirectory

            // Remove existing media
            try? fileManager.removeItem(at: mediaDir)

            // Copy backup media
            try fileManager.copyItem(at: backupMediaURL, to: mediaDir)
        }
        */
    }
    
    // MARK: - Helpers
    
    private func getStoreURL() -> URL {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsURL.appendingPathComponent("default.store")
    }
    
    private func getCardCount(modelContext: ModelContext) async throws -> Int {
        let descriptor = FetchDescriptor<Card>()
        return try modelContext.fetchCount(descriptor)
    }
    
    private func getDeckCount(modelContext: ModelContext) async throws -> Int {
        let descriptor = FetchDescriptor<Deck>()
        return try modelContext.fetchCount(descriptor)
    }
    
    // MARK: - Last Backup Date Persistence
    
    private func loadLastBackupDate() {
        lastBackupDate = UserDefaults.standard.object(forKey: "lastBackupDate") as? Date
    }
    
    private func saveLastBackupDate() {
        UserDefaults.standard.set(lastBackupDate, forKey: "lastBackupDate")
    }
}

// MARK: - Backup Metadata

struct BackupMetadata: Codable {
    let createdAt: Date
    let appVersion: String
    let cardCount: Int
    let deckCount: Int
}

// MARK: - Backup Errors

enum BackupError: LocalizedError {
    case zipCreationFailed
    case unzipFailed
    case invalidBackup
    case databaseCopyFailed
    
    var errorDescription: String? {
        switch self {
        case .zipCreationFailed:
            return "Failed to create backup file"
        case .unzipFailed:
            return "Failed to extract backup file"
        case .invalidBackup:
            return "Invalid or corrupted backup file"
        case .databaseCopyFailed:
            return "Failed to restore database"
        }
    }
}

// MARK: - Backup Document Type

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] = [.zip, UTType(filenameExtension: "ankibackup")!]
    static var writableContentTypes: [UTType] = [UTType(filenameExtension: "ankibackup")!]
    
    var data: Data
    
    init(data: Data) {
        self.data = data
    }
    
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        return FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
