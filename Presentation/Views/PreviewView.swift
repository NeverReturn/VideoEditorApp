import SwiftUI
import AVKit

// MARK: - Preview View
struct PreviewView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: PreviewViewModel

    init(project: Project) {
        _viewModel = StateObject(wrappedValue: PreviewViewModel(project: project))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Video Preview Area
                    videoPreviewArea

                    // Timeline
                    timelineView

                    // Bottom Controls
                    bottomControls
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("返回") {
                        dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: ExportView(project: viewModel.project)) {
                        Text("导出")
                            .foregroundColor(.accentPink)
                            .fontWeight(.semibold)
                    }
                }
            }
        }
    }

    private var videoPreviewArea: some View {
        GeometryReader { geometry in
            ZStack {
                // Current image
                if let currentImage = viewModel.currentImage {
                    Image(uiImage: currentImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Color.backgroundSecondary
                }

                // Text overlay
                if let overlay = viewModel.currentTextOverlay {
                    VStack {
                        if overlay.position == .bottom {
                            Spacer()
                        }
                        Text(overlay.text)
                            .font(.system(size: overlay.fontSize, weight: .bold))
                            .foregroundColor(overlay.color.color)
                            .shadow(color: .black.opacity(0.5), radius: 2, x: 1, y: 1)
                            .padding()
                        if overlay.position == .top {
                            Spacer()
                        }
                    }
                }

                // Play button overlay
                if !viewModel.isPlaying {
                    Button {
                        viewModel.togglePlayback()
                    } label: {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
            }
        }
        .aspectRatio(9/16, contentMode: .fit)
        .background(Color.black)
        .cornerRadius(12)
        .padding()
    }

    private var timelineView: some View {
        VStack(spacing: 8) {
            // Progress bar
            ProgressView(value: viewModel.progress)
                .tint(.accentPink)
                .padding(.horizontal)

            // Time labels
            HStack {
                Text(viewModel.currentTimeString)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                Spacer()
                Text(viewModel.totalDurationString)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            .padding(.horizontal)

            // Timeline thumbnails
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(viewModel.timelineItems.enumerated()), id: \.element.id) { index, item in
                        TimelineThumbnail(
                            thumbnail: item.thumbnail,
                            index: index + 1,
                            isSelected: viewModel.selectedIndex == index,
                            onTap: {
                                viewModel.selectClip(at: index)
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
            .frame(height: 80)
        }
        .padding(.vertical)
        .background(Color.backgroundSecondary)
    }

    private var bottomControls: some View {
        HStack(spacing: 24) {
            // Edit button
            Button {
                viewModel.showingEditor = true
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "pencil")
                        .font(.title2)
                    Text("编辑")
                        .font(.caption)
                }
                .foregroundColor(.textPrimary)
            }

            // Rearrange button
            Button {
                viewModel.showingRearrange = true
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.title2)
                    Text("重排")
                        .font(.caption)
                }
                .foregroundColor(.textPrimary)
            }

            // Play/Pause
            Button {
                viewModel.togglePlayback()
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2)
                    Text(viewModel.isPlaying ? "暂停" : "播放")
                        .font(.caption)
                }
                .foregroundColor(.accentPink)
            }

            // Smart suggest
            Button {
                Task {
                    await viewModel.smartRearrange()
                }
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.title2)
                    Text("智能")
                        .font(.caption)
                }
                .foregroundColor(.textPrimary)
            }
        }
        .padding()
        .background(Color.backgroundTertiary)
        .sheet(isPresented: $viewModel.showingEditor) {
            EditorView(project: $viewModel.project)
        }
    }
}

// MARK: - Timeline Thumbnail
struct TimelineThumbnail: View {
    let thumbnail: UIImage?
    let index: Int
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if let image = thumbnail {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Color.backgroundTertiary
                }
            }
            .frame(width: 50, height: 70)
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isSelected ? Color.accentPink : Color.clear, lineWidth: 2)
            )
            .overlay(
                Text("\(index)")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(4)
                    .background(Color.accentPink)
                    .clipShape(Circle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(4)
            )
        }
    }
}

// MARK: - Preview View Model
@MainActor
class PreviewViewModel: ObservableObject {
    @Published var project: Project
    @Published var isPlaying = false
    @Published var selectedIndex = 0
    @Published var currentTime: TimeInterval = 0
    @Published var showingEditor = false
    @Published var showingRearrange = false

    private var playbackTimer: Timer?
    private let smartArranger = SmartArrangerImpl()

    init(project: Project) {
        self.project = project
    }

    // MARK: - Computed Properties
    var timelineItems: [TimelineItem] {
        project.clips.enumerated().map { TimelineItem(from: $1, index: $0) }
    }

    var progress: Double {
        guard project.totalDuration > 0 else { return 0 }
        return currentTime / project.totalDuration
    }

    var currentImage: UIImage? {
        guard selectedIndex >= 0, selectedIndex < project.clips.count else { return nil }
        return project.clips[selectedIndex].image
    }

    var currentTextOverlay: TextOverlay? {
        guard selectedIndex >= 0, selectedIndex < project.clips.count else { return nil }
        return project.clips[selectedIndex].textOverlay
    }

    var currentTimeString: String {
        formatTime(currentTime)
    }

    var totalDurationString: String {
        formatTime(project.totalDuration)
    }

    // MARK: - Methods
    func selectClip(at index: Int) {
        guard index >= 0, index < project.clips.count else { return }
        selectedIndex = index
        currentTime = calculateTimeForIndex(index)
    }

    func togglePlayback() {
        isPlaying.toggle()

        if isPlaying {
            startPlayback()
        } else {
            stopPlayback()
        }
    }

    private func startPlayback() {
        playbackTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.advancePlayback()
            }
        }
    }

    private func stopPlayback() {
        playbackTimer?.invalidate()
        playbackTimer = nil
    }

    private func advancePlayback() {
        currentTime += 1.0 / 30.0

        // Update selected index based on current time
        var accumulatedTime: TimeInterval = 0
        for (index, clip) in project.clips.enumerated() {
            accumulatedTime += clip.duration
            if currentTime < accumulatedTime {
                if selectedIndex != index {
                    selectedIndex = index
                }
                break
            }
        }

        // Loop playback
        if currentTime >= project.totalDuration {
            currentTime = 0
            selectedIndex = 0
        }
    }

    private func calculateTimeForIndex(_ index: Int) -> TimeInterval {
        var time: TimeInterval = 0
        for i in 0..<index {
            time += project.clips[i].duration
        }
        return time
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let totalSeconds = Int(time)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    func smartRearrange() async {
        // Analyze all clips
        var analyses: [ImageAnalysis] = []
        for clip in project.clips {
            if let image = clip.image {
                let analysis = await smartArranger.analyze(image)
                analyses.append(analysis)
            }
        }

        // Get suggested order
        let suggestedOrder = smartArranger.suggestOrder(analyses: analyses)

        // Reorder clips
        var reorderedClips: [Clip] = []
        for index in suggestedOrder {
            reorderedClips.append(project.clips[index])
        }

        // Apply suggested transitions
        let suggestedTransitions = smartArranger.suggestTransitions(analyses: analyses)
        for i in 0..<min(reorderedClips.count, suggestedTransitions.count) {
            reorderedClips[i].transition = suggestedTransitions[i]
        }

        project.clips = reorderedClips
    }
}

// MARK: - Preview
#Preview {
    PreviewView(project: Project(name: "Test", clips: []))
        .preferredColorScheme(.dark)
}