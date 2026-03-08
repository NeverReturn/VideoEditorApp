import Foundation
import SwiftUI

// MARK: - Project Model
struct Project: Identifiable, Codable {
    let id: UUID
    var name: String
    var clips: [Clip]
    var createdAt: Date
    var updatedAt: Date
    var thumbnailData: Data?
    var exportConfig: ExportConfig

    init(
        id: UUID = UUID(),
        name: String = "新项目",
        clips: [Clip] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        thumbnailData: Data? = nil,
        exportConfig: ExportConfig = ExportConfig()
    ) {
        self.id = id
        self.name = name
        self.clips = clips
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.thumbnailData = thumbnailData
        self.exportConfig = exportConfig
    }

    // Computed properties
    var totalDuration: TimeInterval {
        clips.reduce(0) { $0 + $1.duration }
    }

    var imageCount: Int {
        clips.count
    }

    var thumbnail: UIImage? {
        guard let data = thumbnailData else {
            return clips.first?.image
        }
        return UIImage(data: data)
    }

    var formattedDuration: String {
        let totalSeconds = Int(totalDuration)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: createdAt)
    }
}

// MARK: - Project Summary (for list display)
struct ProjectSummary: Identifiable {
    let id: UUID
    let name: String
    let duration: TimeInterval
    let imageCount: Int
    let createdAt: Date
    let thumbnail: UIImage?

    init(from project: Project) {
        self.id = project.id
        self.name = project.name
        self.duration = project.totalDuration
        self.imageCount = project.imageCount
        self.createdAt = project.createdAt
        self.thumbnail = project.thumbnail
    }
}

// MARK: - Timeline Item (for UI display)
struct TimelineItem: Identifiable {
    let id: UUID
    let clipId: UUID
    let thumbnail: UIImage?
    let duration: TimeInterval
    let index: Int

    init(from clip: Clip, index: Int) {
        self.id = clip.id
        self.clipId = clip.id
        self.thumbnail = clip.image
        self.duration = clip.duration
        self.index = index
    }
}