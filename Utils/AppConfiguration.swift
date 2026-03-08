import Foundation
import UIKit

// MARK: - App Configuration
struct AppConfiguration {
    // Video Settings
    static let defaultClipDuration: TimeInterval = 3.0
    static let defaultTransitionDuration: TimeInterval = 0.5
    static let defaultFrameRate: Int = 30

    // Export Settings
    static let defaultResolution: Resolution = .fullHD
    static let supportedResolutions: [Resolution] = [.hd720, .fullHD, .uhd4K]

    // Limits
    static let maxClipCount: Int = 50
    static let minClipCount: Int = 1
    static let maxClipDuration: TimeInterval = 10.0
    static let minClipDuration: TimeInterval = 1.0

    // UI
    static let animationDuration: Double = 0.3
    static let thumbnailSize: CGSize = CGSize(width: 100, height: 178)

    // Cache
    static let maxCacheSize: Int = 500 * 1024 * 1024 // 500 MB
    static let autoSaveInterval: TimeInterval = 30.0
}

// MARK: - Logger
struct Logger {
    static func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        #if DEBUG
        let fileName = (file as NSString).lastPathComponent
        print("[DEBUG] \(fileName):\(line) \(function) - \(message)")
        #endif
    }

    static func info(_ message: String) {
        print("[INFO] \(message)")
    }

    static func warning(_ message: String) {
        print("[WARNING] \(message)")
    }

    static func error(_ message: String, error: Error? = nil) {
        if let error = error {
            print("[ERROR] \(message): \(error.localizedDescription)")
        } else {
            print("[ERROR] \(message)")
        }
    }
}

// MARK: - Error Types
enum AppError: LocalizedError {
    case mediaImportFailed(Error)
    case videoCompositionFailed(Error)
    case exportFailed(Error)
    case storageError(Error)
    case invalidInput
    case unknown

    var errorDescription: String? {
        switch self {
        case .mediaImportFailed(let error):
            return "导入媒体失败: \(error.localizedDescription)"
        case .videoCompositionFailed(let error):
            return "视频合成失败: \(error.localizedDescription)"
        case .exportFailed(let error):
            return "导出失败: \(error.localizedDescription)"
        case .storageError(let error):
            return "存储错误: \(error.localizedDescription)"
        case .invalidInput:
            return "无效输入"
        case .unknown:
            return "未知错误"
        }
    }
}

// MARK: - Extensions
extension UIImage {
    func resized(to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func cropped(to ratio: CGFloat) -> UIImage {
        let targetWidth = size.height * ratio
        let x = (size.width - targetWidth) / 2

        let cropRect = CGRect(x: x, y: 0, width: targetWidth, height: size.height)

        if let cgImage = cgImage?.cropping(to: cropRect) {
            return UIImage(cgImage: cgImage, scale: scale, orientation: imageOrientation)
        }
        return self
    }
}

extension TimeInterval {
    var formatted: String {
        let totalSeconds = Int(self)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

extension Date {
    var formatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: self)
    }
}