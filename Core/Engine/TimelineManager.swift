import Foundation
import Combine
import SwiftUI

// MARK: - Timeline Manager
@MainActor
class TimelineManager: ObservableObject {
    // Published properties
    @Published var clips: [Clip] = []
    @Published var currentIndex: Int = 0
    @Published var currentTime: TimeInterval = 0
    @Published var isPlaying: Bool = false
    @Published var selectedClipId: UUID?

    // Computed properties
    var totalDuration: TimeInterval {
        clips.reduce(0) { $0 + $1.duration }
    }

    var progress: Double {
        guard totalDuration > 0 else { return 0 }
        return currentTime / totalDuration
    }

    var currentClipIndex: Int {
        var accumulatedTime: TimeInterval = 0
        for (index, clip) in clips.enumerated() {
            accumulatedTime += clip.duration
            if currentTime < accumulatedTime {
                return index
            }
        }
        return clips.count - 1
    }

    var currentClip: Clip? {
        guard !clips.isEmpty, currentClipIndex >= 0, currentClipIndex < clips.count else {
            return nil
        }
        return clips[currentClipIndex]
    }

    // MARK: - Clip Management
    func addClip(_ clip: Clip) {
        clips.append(clip)
    }

    func addClips(_ newClips: [Clip]) {
        clips.append(contentsOf: newClips)
    }

    func removeClip(at index: Int) {
        guard index >= 0, index < clips.count else { return }
        clips.remove(at: index)
        if currentIndex >= clips.count {
            currentIndex = max(0, clips.count - 1)
        }
    }

    func removeClip(withId id: UUID) {
        if let index = clips.firstIndex(where: { $0.id == id }) {
            removeClip(at: index)
        }
    }

    func reorderClips(from source: IndexSet, to destination: Int) {
        clips.move(fromOffsets: source, toOffset: destination)
    }

    func swapClips(_ index1: Int, _ index2: Int) {
        guard index1 >= 0, index1 < clips.count,
              index2 >= 0, index2 < clips.count,
              index1 != index2 else { return }
        clips.swapAt(index1, index2)
    }

    // MARK: - Transition Management
    func applyTransition(_ transition: TransitionType, toClipAt index: Int) {
        guard index >= 0, index < clips.count else { return }
        clips[index].transition = transition
    }

    func applyTransitionToAll(_ transition: TransitionType) {
        for i in 0..<clips.count {
            clips[i].transition = transition
        }
    }

    // MARK: - Duration Management
    func updateDuration(_ duration: TimeInterval, forClipAt index: Int) {
        guard index >= 0, index < clips.count else { return }
        clips[index].duration = duration
    }

    func setAllDurations(_ duration: TimeInterval) {
        for i in 0..<clips.count {
            clips[i].duration = duration
        }
    }

    // MARK: - Text Overlay
    func updateTextOverlay(_ overlay: TextOverlay, forClipAt index: Int) {
        guard index >= 0, index < clips.count else { return }
        clips[index].textOverlay = overlay
    }

    func removeTextOverlay(forClipAt index: Int) {
        guard index >= 0, index < clips.count else { return }
        clips[index].textOverlay = nil
    }

    // MARK: - Filter
    func applyFilter(_ filter: FilterType, toClipAt index: Int) {
        guard index >= 0, index < clips.count else { return }
        clips[index].filter = filter
    }

    // MARK: - Playback Control
    func seek(to time: TimeInterval) {
        currentTime = max(0, min(time, totalDuration))
    }

    func seekToClip(at index: Int) {
        guard index >= 0, index < clips.count else { return }
        var time: TimeInterval = 0
        for i in 0..<index {
            time += clips[i].duration
        }
        currentTime = time
        currentIndex = index
    }

    func nextClip() {
        guard currentIndex < clips.count - 1 else { return }
        seekToClip(at: currentIndex + 1)
    }

    func previousClip() {
        guard currentIndex > 0 else { return }
        seekToClip(at: currentIndex - 1)
    }

    func reset() {
        clips.removeAll()
        currentIndex = 0
        currentTime = 0
        isPlaying = false
        selectedClipId = nil
    }

    // MARK: - Project Conversion
    func loadProject(_ project: Project) {
        clips = project.clips
        currentIndex = 0
        currentTime = 0
        isPlaying = false
    }

    func toProject(name: String, thumbnail: UIImage? = nil) -> Project {
        Project(
            name: name,
            clips: clips,
            thumbnailData: thumbnail?.pngData()
        )
    }
}

// MARK: - Playback Timer
class PlaybackTimer {
    private var timer: Timer?
    private var startTime: Date?
    private var accumulatedTime: TimeInterval = 0
    private let onUpdate: (TimeInterval) -> Void

    init(onUpdate: @escaping (TimeInterval) -> Void) {
        self.onUpdate = onUpdate
    }

    func start(from time: TimeInterval = 0) {
        accumulatedTime = time
        startTime = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func reset() {
        stop()
        accumulatedTime = 0
        startTime = nil
    }

    private func tick() {
        guard let startTime = startTime else { return }
        let elapsed = Date().timeIntervalSince(startTime) + accumulatedTime
        onUpdate(elapsed)
    }
}