import SwiftUI
import Photos
import Combine

// MARK: - Export View
struct ExportView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ExportViewModel

    init(project: Project) {
        _viewModel = StateObject(wrappedValue: ExportViewModel(project: project))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                if viewModel.isExporting {
                    exportProgressView
                } else if viewModel.exportCompleted {
                    exportCompletedView
                } else {
                    exportSettingsView
                }
            }
            .navigationTitle("导出")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }
            }
            .alert("导出成功", isPresented: $viewModel.showingSuccessAlert) {
                Button("好的") {
                    dismiss()
                }
            } message: {
                Text("视频已保存到相册")
            }
            .alert("导出失败", isPresented: $viewModel.showingErrorAlert) {
                Button("确定") {}
            } message: {
                Text(viewModel.errorMessage)
            }
        }
    }

    private var exportSettingsView: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Preview
                if let thumbnail = viewModel.project.thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .aspectRatio(9/16, contentMode: .fit)
                        .frame(maxWidth: 200)
                        .cornerRadius(12)
                        .shadow(radius: 10)
                }

                // Resolution
                VStack(alignment: .leading, spacing: 12) {
                    Text("分辨率")
                        .font(.headline)
                        .foregroundColor(.textPrimary)

                    ForEach(Resolution.allCases, id: \.self) { resolution in
                        resolutionOption(resolution)
                    }
                }
                .padding()
                .background(Color.backgroundSecondary)
                .cornerRadius(12)

                // Frame Rate
                VStack(alignment: .leading, spacing: 12) {
                    Text("帧率")
                        .font(.headline)
                        .foregroundColor(.textPrimary)

                    ForEach(FrameRate.allCases, id: \.self) { frameRate in
                        frameRateOption(frameRate)
                    }
                }
                .padding()
                .background(Color.backgroundSecondary)
                .cornerRadius(12)

                // Export Info
                HStack {
                    VStack(alignment: .leading) {
                        Text("预计时长")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text(viewModel.project.formattedDuration)
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                    }

                    Spacer()

                    VStack(alignment: .trailing) {
                        Text("图片数量")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("\(viewModel.project.imageCount) 张")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                    }
                }
                .padding()
                .background(Color.backgroundSecondary)
                .cornerRadius(12)

                // Export Button
                Button {
                    Task {
                        await viewModel.startExport()
                    }
                } label: {
                    HStack {
                        Image(systemName: "arrow.down.to.line")
                        Text("开始导出")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.accentPink)
                    .cornerRadius(12)
                }
            }
            .padding()
        }
    }

    private func resolutionOption(_ resolution: Resolution) -> some View {
        Button {
            viewModel.config.resolution = resolution
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text(resolution.rawValue)
                        .font(.subheadline)
                        .foregroundColor(.textPrimary)

                    Text(resolution.description)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }

                Spacer()

                if viewModel.config.resolution == resolution {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentPink)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func frameRateOption(_ frameRate: FrameRate) -> some View {
        Button {
            viewModel.config.frameRate = frameRate
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(frameRate.rawValue) fps")
                        .font(.subheadline)
                        .foregroundColor(.textPrimary)

                    Text(frameRate.description)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }

                Spacer()

                if viewModel.config.frameRate == frameRate {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentPink)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var exportProgressView: some View {
        VStack(spacing: 32) {
            // Progress Circle
            ZStack {
                Circle()
                    .stroke(Color.backgroundTertiary, lineWidth: 12)
                    .frame(width: 150, height: 150)

                Circle()
                    .trim(from: 0, to: viewModel.exportProgress)
                    .stroke(
                        Color.accentPink,
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: viewModel.exportProgress)

                VStack {
                    Text("\(Int(viewModel.exportProgress * 100))%")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.textPrimary)

                    Text("导出中...")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
            }

            // Progress Details
            VStack(spacing: 8) {
                Text(viewModel.exportStatus)
                    .font(.subheadline)
                    .foregroundColor(.textPrimary)

                ProgressView(value: viewModel.exportProgress)
                    .tint(.accentPink)
            }
            .padding(.horizontal, 32)

            // Cancel Button
            Button {
                viewModel.cancelExport()
            } label: {
                Text("取消")
                    .foregroundColor(.textSecondary)
            }
        }
    }

    private var exportCompletedView: some View {
        VStack(spacing: 32) {
            // Success Icon
            ZStack {
                Circle()
                    .fill(Color.accentGreen.opacity(0.2))
                    .frame(width: 120, height: 120)

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.accentGreen)
            }

            VStack(spacing: 8) {
                Text("导出成功!")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.textPrimary)

                Text("视频已保存到相册")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
            }

            // Action Buttons
            VStack(spacing: 16) {
                Button {
                    viewModel.saveToPhotoLibrary()
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                        Text("保存到相册")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.accentPink)
                    .cornerRadius(12)
                }

                Button {
                    viewModel.shareVideo()
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("分享到...")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.accentPink)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.backgroundSecondary)
                    .cornerRadius(12)
                }

                Button {
                    dismiss()
                } label: {
                    Text("完成")
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Export View Model
@MainActor
class ExportViewModel: ObservableObject {
    @Published var project: Project
    @Published var config: ExportConfig = ExportConfig()
    @Published var isExporting = false
    @Published var exportCompleted = false
    @Published var exportProgress: Double = 0
    @Published var exportStatus: String = "准备导出..."
    @Published var showingSuccessAlert = false
    @Published var showingErrorAlert = false
    @Published var errorMessage = ""

    private let videoComposer = VideoComposerImpl()
    private var exportedVideoURL: URL?
    private var progressCancellable: AnyCancellable?

    init(project: Project) {
        self.project = project
    }

    func startExport() async {
        isExporting = true
        exportCompleted = false
        exportProgress = 0
        exportStatus = "正在渲染..."

        // Set up progress monitoring
        progressCancellable = videoComposer.progress.sink { [weak self] progress in
            Task { @MainActor in
                self?.exportProgress = progress
                self?.updateExportStatus(progress: progress)
            }
        }

        do {
            // Start composition with clips directly
            exportedVideoURL = try await videoComposer.compose(
                clips: project.clips,
                config: config
            )

            exportCompleted = true
            showingSuccessAlert = true
        } catch {
            errorMessage = error.localizedDescription
            showingErrorAlert = true
        }

        isExporting = false
    }

    func cancelExport() {
        videoComposer.cancel()
        isExporting = false
        exportProgress = 0
        exportStatus = "已取消"
    }

    func saveToPhotoLibrary() {
        guard let url = exportedVideoURL else { return }

        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
        } completionHandler: { success, error in
            if success {
                Task { @MainActor in
                    self.showingSuccessAlert = true
                }
            }
        }
    }

    func shareVideo() {
        // This would typically present a UIActivityViewController
        // For now, we'll just mark this as a placeholder
        // The actual sharing is handled by the parent view
    }

    private func updateExportStatus(progress: Double) {
        if progress < 0.3 {
            exportStatus = "正在处理图片..."
        } else if progress < 0.6 {
            exportStatus = "正在渲染过渡效果..."
        } else if progress < 0.9 {
            exportStatus = "正在合成视频..."
        } else {
            exportStatus = "即将完成..."
        }
    }
}

// MARK: - Preview
#Preview {
    ExportView(project: Project(name: "Test", clips: []))
        .preferredColorScheme(.dark)
}