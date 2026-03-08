import SwiftUI

// MARK: - Home View
struct HomeView: View {
    @EnvironmentObject var container: DIContainer
    @StateObject private var viewModel: HomeViewModel

    init() {
        // Initialize without container reference
        _viewModel = StateObject(wrappedValue: HomeViewModel())
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                VStack(spacing: 40) {
                    // Logo and Title
                    VStack(spacing: 16) {
                        Image(systemName: "video.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.accentPink)

                        Text("Video Maker")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.textPrimary)

                        Text("轻松创建精彩视频")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                    .padding(.top, 80)

                    Spacer()

                    // Action Buttons
                    VStack(spacing: 16) {
                        NavigationLink(destination: ImagePickerView()) {
                            PrimaryButton(
                                title: "✨ 开始创作",
                                icon: "sparkles"
                            )
                        }

                        NavigationLink(destination: MyProjectsView()) {
                            SecondaryButton(
                                title: "📁 我的项目",
                                icon: "folder.fill"
                            )
                        }
                    }
                    .padding(.horizontal, 32)

                    Spacer()
                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Home View Model
class HomeViewModel: ObservableObject {
    @Published var recentProjects: [ProjectSummary] = []
    @Published var isLoading = false

    private let projectRepository = ProjectRepositoryImpl()

    func loadRecentProjects() async {
        isLoading = true
        do {
            recentProjects = try await projectRepository.list()
        } catch {
            print("Failed to load projects: \(error)")
        }
        isLoading = false
    }
}

// MARK: - Preview
#Preview {
    HomeView()
        .preferredColorScheme(.dark)
}