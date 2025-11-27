//
//  ImageManager.swift
//  Anki
//
//  Handles image storage, compression, and retrieval
//

import Foundation
import SwiftUI
import PhotosUI

// MARK: - Image Manager

@MainActor
class ImageManager: ObservableObject {
    
    static let shared = ImageManager()
    
    private let fileManager = FileManager.default
    private let mediaFolderName = "CardMedia"
    private let compressionQuality: CGFloat = 0.7
    private let maxImageDimension: CGFloat = 1920 // Max width or height
    
    private var mediaDirectoryURL: URL {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsURL.appendingPathComponent(mediaFolderName)
    }
    
    private init() {
        createMediaDirectoryIfNeeded()
    }
    
    // MARK: - Directory Management
    
    private func createMediaDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: mediaDirectoryURL.path) {
            do {
                try fileManager.createDirectory(at: mediaDirectoryURL, withIntermediateDirectories: true)
            } catch {
                print("Error creating media directory: \(error)")
            }
        }
    }
    
    // MARK: - Save Image
    
    func saveImage(_ image: UIImage) async -> String? {
        guard let resizedImage = resizeImage(image),
              let imageData = resizedImage.jpegData(compressionQuality: compressionQuality) else {
            return nil
        }
        
        let filename = "\(UUID().uuidString).jpg"
        let fileURL = mediaDirectoryURL.appendingPathComponent(filename)
        
        do {
            try imageData.write(to: fileURL)
            return filename
        } catch {
            print("Error saving image: \(error)")
            return nil
        }
    }
    
    func saveImage(from photosPickerItem: PhotosPickerItem) async -> String? {
        guard let data = try? await photosPickerItem.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            return nil
        }
        
        return await saveImage(image)
    }
    
    // MARK: - Load Image
    
    func loadImage(filename: String) -> UIImage? {
        let fileURL = mediaDirectoryURL.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }
    
    func imageURL(for filename: String) -> URL {
        return mediaDirectoryURL.appendingPathComponent(filename)
    }
    
    // MARK: - Delete Image
    
    func deleteImage(filename: String) {
        let fileURL = mediaDirectoryURL.appendingPathComponent(filename)
        try? fileManager.removeItem(at: fileURL)
    }
    
    // MARK: - Image Resizing
    
    private func resizeImage(_ image: UIImage) -> UIImage? {
        let size = image.size
        
        // Check if resizing is needed
        if size.width <= maxImageDimension && size.height <= maxImageDimension {
            return image
        }
        
        // Calculate new size maintaining aspect ratio
        let ratio = min(maxImageDimension / size.width, maxImageDimension / size.height)
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
    
    // MARK: - Get All Media Files
    
    func getAllMediaFilenames() -> [String] {
        do {
            return try fileManager.contentsOfDirectory(atPath: mediaDirectoryURL.path)
        } catch {
            return []
        }
    }
    
    // MARK: - Calculate Storage Used
    
    func calculateStorageUsed() -> Int64 {
        var totalSize: Int64 = 0
        
        do {
            let files = try fileManager.contentsOfDirectory(at: mediaDirectoryURL, includingPropertiesForKeys: [.fileSizeKey])
            for file in files {
                let attributes = try file.resourceValues(forKeys: [.fileSizeKey])
                totalSize += Int64(attributes.fileSize ?? 0)
            }
        } catch {
            print("Error calculating storage: \(error)")
        }
        
        return totalSize
    }
    
    var formattedStorageUsed: String {
        let bytes = calculateStorageUsed()
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
    
    // MARK: - Media Directory URL (for backup)
    
    var mediaDirectory: URL {
        return mediaDirectoryURL
    }
}

// MARK: - Image View Helper

struct CardImage: View {
    let filename: String?
    let contentMode: ContentMode
    
    @State private var image: UIImage?
    
    init(filename: String?, contentMode: ContentMode = .fit) {
        self.filename = filename
        self.contentMode = contentMode
    }
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundColor(.gray)
                    }
            }
        }
        .task {
            if let filename = filename {
                image = ImageManager.shared.loadImage(filename: filename)
            }
        }
    }
}
