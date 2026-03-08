import SwiftUI

// MARK: - My Projects View
struct MyProjectsView: View {
    @StateObject private var viewModel = MyProjectsViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                if viewModel.projects.isEmpty {
                    emptyStateView
                } else {
                    projectListView
                }
            }
            .navigationTitle("我的项目")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                        .foregroundColor(.accentPink)
                }
            }
            .refreshable {
                await viewModel.loadProjects()
            }
            .task {
                await viewModel.loadProjects()
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("暂无项目")
                .font(.title2)
                .foregroundColor(.textPrimary)

            Text("点击\"开始创作\"创建您的第一个视频")
                .font(.subheadline)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)

            NavigationLink(destination: ImagePickerView()) {
                Text("开始创作")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: 200)
                    .background(Color.accentPink)
                    .cornerRadius(12)
            }
        }
    }

    private var projectListView: some View {
        List {
            ForEach(viewModel.projects) { project in
                NavigationLink(destination: PreviewView(project: viewModel.loadProject(id: project.id))) {
                    ProjectRow(project: project)
                }
                .listRowBackground(Color.backgroundSecondary)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }
            .onDelete { indexSet in
                Task {
                    await viewModel.deleteProjects(at: indexSet)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }
}

// MARK: - Project Row
struct ProjectRow: View {
    let project: ProjectSummary

    var body: some View {
        HStack(spacing: 16) {
            // Thumbnail
            if let thumbnail = project.thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 80, height: 120)
                    .cornerRadius(8)
            } else {
                Rectangle()
                    .fill(Color.backgroundTertiary)
                    .frame(width: 80, height: 120)
                    .cornerRadius(8)
                    .overlay(
                        Image(systemName: "video")
                            .foregroundColor(.gray)
                    )
            }

            // Info
            VStack(alignment: .leading, spacing: 8) {
                Text(project.name)
                    .font(.headline)
                    .foregroundColor(.textPrimary)

                HStack {
                    Image(systemName: "clock")
                        .font(.caption)
                    Text(formatDuration(project.duration))
                }
                .font(.caption)
                .foregroundColor(.textSecondary)

                HStack {
                    Image(systemName: "photo")
                        .font(.caption)
                    Text("\(project.imageCount) 张图片")
                }
                .font(.caption)
                .foregroundColor(.textSecondary)

                Text(formatDate(project.createdAt))
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = Int(duration)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

// MARK: - My Projects View Model
@MainActor
class MyProjectsViewModel: ObservableObject {
    @Published var projects: [ProjectSummary] = []
    @Published var isLoading = false

    private let repository = ProjectRepositoryImpl()

    func loadProjects() async {
        isLoading = true
        do {
            projects = try await repository.list()
        } catch {
            print("Failed to load projects: \(error)")
        }
        isLoading = false
    }

    func loadProject(id: UUID) -> Project {
        // This should be async in production
        // For now, return a placeholder
        Project(id: id, name: "Loading...")
    }

    func deleteProjects(at offsets: IndexSet) async {
        for index in offsets {
            do {
                try await repository.delete(id: projects[index].id)
            } catch {
                print("Failed to delete project: \(error)")
            }
        }
        projects.remove(atOffsets: offsets)
    }
}

// MARK: - Preview
#Preview {
    MyProjectsView()
        .preferredColorScheme(.dark)
}