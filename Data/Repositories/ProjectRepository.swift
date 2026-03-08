import Foundation
import UIKit

// MARK: - Project Repository Protocol
protocol ProjectRepository {
    func save(_ project: Project) async throws
    func load(id: UUID) async throws -> Project
    func list() async throws -> [ProjectSummary]
    func delete(id: UUID) async throws
    func exists(id: UUID) -> Bool
}

// MARK: - Project Repository Implementation
class ProjectRepositoryImpl: ProjectRepository {
    private let fileManager = FileManager.default
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var projectsDirectory: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let projectsDir = appSupport.appendingPathComponent("Projects", isDirectory: true)

        if !fileManager.fileExists(atPath: projectsDir.path) {
            try? fileManager.createDirectory(at: projectsDir, withIntermediateDirectories: true)
        }

        return projectsDir
    }

    init() {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func save(_ project: Project) async throws {
        let fileURL = projectsDirectory.appendingPathComponent("\(project.id.uuidString).json")

        // Update the project's updated date
        var updatedProject = project
        updatedProject.updatedAt = Date()

        let data = try encoder.encode(updatedProject)
        try data.write(to: fileURL)
    }

    func load(id: UUID) async throws -> Project {
        let fileURL = projectsDirectory.appendingPathComponent("\(id.uuidString).json")

        guard fileManager.fileExists(atPath: fileURL.path) else {
            throw ProjectRepositoryError.projectNotFound
        }

        let data = try Data(contentsOf: fileURL)
        let project = try decoder.decode(Project.self, from: data)

        return project
    }

    func list() async throws -> [ProjectSummary] {
        let contents = try fileManager.contentsOfDirectory(
            at: projectsDirectory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )

        let jsonFiles = contents.filter { $0.pathExtension == "json" }
        var summaries: [ProjectSummary] = []

        for fileURL in jsonFiles {
            do {
                let data = try Data(contentsOf: fileURL)
                let project = try decoder.decode(Project.self, from: data)
                summaries.append(ProjectSummary(from: project))
            } catch {
                print("Error loading project from \(fileURL): \(error)")
            }
        }

        // Sort by creation date, newest first
        return summaries.sorted { $0.createdAt > $1.createdAt }
    }

    func delete(id: UUID) async throws {
        let fileURL = projectsDirectory.appendingPathComponent("\(id.uuidString).json")

        guard fileManager.fileExists(atPath: fileURL.path) else {
            throw ProjectRepositoryError.projectNotFound
        }

        try fileManager.removeItem(at: fileURL)
    }

    func exists(id: UUID) -> Bool {
        let fileURL = projectsDirectory.appendingPathComponent("\(id.uuidString).json")
        return fileManager.fileExists(atPath: fileURL.path)
    }
}

// MARK: - Errors
enum ProjectRepositoryError: LocalizedError {
    case projectNotFound
    case saveFailed
    case loadFailed

    var errorDescription: String? {
        switch self {
        case .projectNotFound:
            return "Project not found"
        case .saveFailed:
            return "Failed to save project"
        case .loadFailed:
            return "Failed to load project"
        }
    }
}

// MARK: - Auto Save Manager
@MainActor
class AutoSaveManager {
    private var saveTask: Task<Void, Never>?
    private let saveInterval: TimeInterval = 30 // 30 seconds
    private let repository: ProjectRepository
    private(set) var lastSaveDate: Date?

    init(repository: ProjectRepository) {
        self.repository = repository
    }

    func scheduleAutoSave(for project: Project, modified: @escaping () -> Project) {
        saveTask?.cancel()

        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(self?.saveInterval ?? 30) * 1_000_000_000)

            guard !Task.isCancelled else { return }

            do {
                let currentProject = modified()
                try await self?.repository.save(currentProject)
                await MainActor.run {
                    self?.lastSaveDate = Date()
                }
                print("Auto-saved project: \(currentProject.name)")
            } catch {
                print("Auto-save failed: \(error)")
            }
        }
    }

    func cancel() {
        saveTask?.cancel()
        saveTask = nil
    }
}