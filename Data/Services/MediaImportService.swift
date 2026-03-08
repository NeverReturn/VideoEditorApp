import UIKit
import PhotosUI

// MARK: - Media Item Model
struct MediaItem: Identifiable {
    let id: UUID
    let originalImage: UIImage
    let processedImage: UIImage
    let source: MediaSource
    let createdAt: Date

    init(
        id: UUID = UUID(),
        originalImage: UIImage,
        processedImage: UIImage,
        source: MediaSource = .photoLibrary,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.originalImage = originalImage
        self.processedImage = processedImage
        self.source = source
        self.createdAt = createdAt
    }
}

enum MediaSource {
    case photoLibrary
    case files
    case camera
}

// MARK: - Media Import Service Protocol
protocol MediaImportService {
    func requestPhotoLibraryAccess() async -> Bool
    func importFromPhotoLibrary(maxCount: Int) async throws -> [MediaItem]
}

// MARK: - Media Import Service Implementation
class MediaImportServiceImpl: MediaImportService, ObservableObject {
    @Published var hasPhotoLibraryAccess = false

    func requestPhotoLibraryAccess() async -> Bool {
        return await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                continuation.resume(returning: status == .authorized || status == .limited)
            }
        }
    }

    func importFromPhotoLibrary(maxCount: Int = 50) async throws -> [MediaItem] {
        try await withCheckedThrowingContinuation { continuation in
            var configuration = PHPickerConfiguration(photoLibrary: .shared())
            configuration.selectionLimit = maxCount
            configuration.filter = .images

            let picker = PHPickerViewController(configuration: configuration)

            // We'll handle this through the view's picker
            // This is a placeholder for programmatic access
            continuation.resume(returning: [])
        }
    }
}

// MARK: - Image Processing Service Protocol
protocol ImageProcessingService {
    func processFor9_16(_ image: UIImage) -> UIImage
    func resize(_ image: UIImage, to size: CGSize) -> UIImage
    func generateThumbnail(_ image: UIImage, size: CGSize) -> UIImage
}

// MARK: - Image Processing Service Implementation
class ImageProcessingServiceImpl: ImageProcessingService {

    /// Process image to fit 9:16 aspect ratio (vertical video format)
    func processFor9_16(_ image: UIImage) -> UIImage {
        let targetRatio: CGFloat = 9.0 / 16.0
        let imageRatio = image.size.width / image.size.height

        var processedImage: UIImage

        if imageRatio > targetRatio {
            // Image is wider than 9:16, need to crop horizontally
            let targetWidth = image.size.height * targetRatio
            let x = (image.size.width - targetWidth) / 2
            let cropRect = CGRect(
                x: x,
                y: 0,
                width: targetWidth,
                height: image.size.height
            )

            if let cgImage = image.cgImage?.cropping(to: cropRect) {
                processedImage = UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
            } else {
                processedImage = image
            }
        } else if imageRatio < targetRatio {
            // Image is taller than 9:16, need to crop vertically or add padding
            // We'll add padding on top and bottom
            processedImage = addPadding(to: image, targetRatio: targetRatio)
        } else {
            // Already 9:16
            processedImage = image
        }

        return processedImage
    }

    private func addPadding(to image: UIImage, targetRatio: CGFloat) -> UIImage {
        let imageWidth = image.size.width
        let targetHeight = imageWidth / targetRatio

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: imageWidth, height: targetHeight))

        return renderer.image { context in
            // Fill with black background
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: imageWidth, height: targetHeight))

            // Draw image centered vertically
            let imageHeight = image.size.height
            let yOffset = (targetHeight - imageHeight) / 2

            image.draw(in: CGRect(x: 0, y: yOffset, width: imageWidth, height: imageHeight))
        }
    }

    func resize(_ image: UIImage, to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func generateThumbnail(_ image: UIImage, size: CGSize = CGSize(width: 200, height: 356)) -> UIImage {
        return resize(image, to: size)
    }
}

// MARK: - PHPicker Result Handler
extension ImageProcessingServiceImpl {
    func processPickerResult(_ results: [PHPickerResult]) async -> [MediaItem] {
        var items: [MediaItem] = []

        for result in results {
            do {
                let image = try await loadImageFromResult(result)
                let processedImage = processFor9_16(image)

                let item = MediaItem(
                    originalImage: image,
                    processedImage: processedImage,
                    source: .photoLibrary
                )
                items.append(item)
            } catch {
                print("Error loading image: \(error)")
            }
        }

        return items
    }

    private func loadImageFromResult(_ result: PHPickerResult) async throws -> UIImage {
        return try await withCheckedThrowingContinuation { continuation in
            result.itemProvider.loadObject(ofClass: UIImage.self) { object, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let image = object as? UIImage {
                    continuation.resume(returning: image)
                } else {
                    continuation.resume(throwing: NSError(domain: "ImageProcessing", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to load image"]))
                }
            }
        }
    }
}