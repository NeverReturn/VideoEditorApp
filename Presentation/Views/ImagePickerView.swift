import SwiftUI
import PhotosUI

// MARK: - Image Picker View
struct ImagePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ImagePickerViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                if viewModel.selectedImages.isEmpty {
                    // Empty state - show photo picker
                    emptyStateView
                } else {
                    // Images selected - show grid
                    selectedImagesView
                }
            }
            .navigationTitle("选择图片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Text("\(viewModel.selectedImages.count)/50")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
            }
            .sheet(isPresented: $viewModel.showingPhotoPicker) {
                PhotoPickerView(
                    selectedImages: $viewModel.selectedImages,
                    maxCount: 50
                )
            }
            .sheet(isPresented: $viewModel.showingGenerationProgress) {
                GenerationProgressView(
                    progress: viewModel.generationProgress,
                    status: viewModel.generationStatus
                )
            }
            .fullScreenCover(isPresented: $viewModel.showingPreview) {
                if let project = viewModel.generatedProject {
                    PreviewView(project: project)
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("选择图片开始创作")
                .font(.title2)
                .foregroundColor(.textPrimary)

            Text("从相册中选择 1-50 张图片")
                .font(.subheadline)
                .foregroundColor(.textSecondary)

            Button {
                viewModel.showingPhotoPicker = true
            } label: {
                Text("打开相册")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: 200)
                    .background(Color.accentPink)
                    .cornerRadius(12)
            }
        }
    }

    private var selectedImagesView: some View {
        VStack {
            // Image Grid
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(viewModel.selectedImages) { item in
                        SelectedImageCell(
                            image: item.processedImage,
                            order: viewModel.orderForImage(item),
                            onRemove: {
                                viewModel.removeImage(item)
                            }
                        )
                    }
                }
                .padding()
            }

            // Bottom Action Bar
            VStack(spacing: 16) {
                // Quick add more button
                Button {
                    viewModel.showingPhotoPicker = true
                } label: {
                    HStack {
                        Image(systemName: "plus")
                        Text("添加更多图片")
                    }
                    .font(.subheadline)
                    .foregroundColor(.accentPink)
                }

                // Generate button
                Button {
                    Task {
                        await viewModel.generateVideo()
                    }
                } label: {
                    HStack {
                        Image(systemName: "sparkles")
                        Text("一键生成视频")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.accentPink)
                    .cornerRadius(12)
                }
                .padding(.horizontal)

                Text("已选择 \(viewModel.selectedImages.count) 张图片")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            .padding()
            .background(Color.backgroundSecondary)
        }
    }
}

// MARK: - Selected Image Cell
struct SelectedImageCell: View {
    let image: UIImage
    let order: Int
    let onRemove: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(height: 150)
                .clipped()
                .cornerRadius(8)

            // Order badge
            if order > 0 {
                Text("\(order)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(6)
                    .background(Color.accentPink)
                    .clipShape(Circle())
                    .padding(6)
            }

            // Remove button
            Button {
                onRemove()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.white)
                    .background(Circle().fill(Color.black.opacity(0.5)))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(4)
        }
    }
}

// MARK: - Photo Picker (PHPicker wrapper)
struct PhotoPickerView: UIViewControllerRepresentable {
    @Binding var selectedImages: [MediaItem]
    let maxCount: Int

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.selectionLimit = maxCount
        configuration.filter = .images

        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoPickerView
        private let imageProcessor = ImageProcessingServiceImpl()

        init(_ parent: PhotoPickerView) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)

            Task {
                var newItems: [MediaItem] = []

                for result in results {
                    if let image = try? await loadImage(from: result) {
                        let processed = imageProcessor.processFor9_16(image)
                        let item = MediaItem(
                            originalImage: image,
                            processedImage: processed
                        )
                        newItems.append(item)
                    }
                }

                await MainActor.run {
                    parent.selectedImages.append(contentsOf: newItems)
                }
            }
        }

        private func loadImage(from result: PHPickerResult) async throws -> UIImage {
            try await withCheckedThrowingContinuation { continuation in
                result.itemProvider.loadObject(ofClass: UIImage.self) { object, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else if let image = object as? UIImage {
                        continuation.resume(returning: image)
                    } else {
                        continuation.resume(throwing: NSError(domain: "PhotoPicker", code: -1, userInfo: nil))
                    }
                }
            }
        }
    }
}

// MARK: - Image Picker View Model
@MainActor
class ImagePickerViewModel: ObservableObject {
    @Published var selectedImages: [MediaItem] = []
    @Published var showingPhotoPicker = false
    @Published var showingGenerationProgress = false
    @Published var showingPreview = false
    @Published var generationProgress: Double = 0
    @Published var generationStatus: String = "正在智能编排..."
    @Published var generatedProject: Project?

    private let smartArranger = SmartArrangerImpl()
    private let imageProcessor = ImageProcessingServiceImpl()

    func orderForImage(_ item: MediaItem) -> Int {
        guard let index = selectedImages.firstIndex(where: { $0.id == item.id }) else {
            return 0
        }
        return index + 1
    }

    func removeImage(_ item: MediaItem) {
        selectedImages.removeAll { $0.id == item.id }
    }

    func generateVideo() async {
        guard !selectedImages.isEmpty else { return }

        showingGenerationProgress = true
        generationProgress = 0
        generationStatus = "正在分析图片..."

        // Analyze images
        var analyses: [ImageAnalysis] = []
        for (index, item) in selectedImages.enumerated() {
            generationStatus = "分析图片 \(index + 1)/\(selectedImages.count)..."
            generationProgress = Double(index) / Double(selectedImages.count) * 0.3
            let analysis = await smartArranger.analyze(item.processedImage)
            analyses.append(analysis)
        }

        // Smart arrange
        generationStatus = "正在智能编排..."
        generationProgress = 0.3

        // Get suggested order
        let suggestedOrder = smartArranger.suggestOrder(analyses: analyses)
        var reorderedItems: [MediaItem] = []
        for index in suggestedOrder {
            reorderedItems.append(selectedImages[index])
        }

        // Get suggested transitions
        generationStatus = "选择最佳过渡效果..."
        generationProgress = 0.5
        let suggestedTransitions = smartArranger.suggestTransitions(analyses: analyses)

        // Create clips
        generationStatus = "创建时间线..."
        generationProgress = 0.7

        var clips: [Clip] = []
        for (index, item) in reorderedItems.enumerated() {
            let clip = Clip(
                imageData: item.processedImage.pngData() ?? Data(),
                duration: 3.0,
                transition: index < suggestedTransitions.count ? suggestedTransitions[index] : nil
            )
            clips.append(clip)
        }

        // Create project
        generationStatus = "完成!"
        generationProgress = 1.0

        let project = Project(
            name: "视频 \(DateFormatter.shortDate.string(from: Date()))",
            clips: clips,
            thumbnailData: reorderedItems.first?.processedImage.pngData()
        )

        self.generatedProject = project

        // Small delay for visual effect
        try? await Task.sleep(nanoseconds: 500_000_000)

        showingGenerationProgress = false
        showingPreview = true
    }
}

// MARK: - Date Formatter Extension
extension DateFormatter {
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter
    }()
}

// MARK: - Preview
#Preview {
    ImagePickerView()
        .preferredColorScheme(.dark)
}