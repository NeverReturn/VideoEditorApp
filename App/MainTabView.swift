import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("首页")
                }
                .tag(0)

            EditorPlaceholderView()
                .tabItem {
                    Image(systemName: "slider.horizontal.3")
                    Text("编辑")
                }
                .tag(1)

            MyProjectsView()
                .tabItem {
                    Image(systemName: "folder.fill")
                    Text("我的")
                }
                .tag(2)
        }
        .tint(.accentPink)
    }
}

struct EditorPlaceholderView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 60))
                    .foregroundColor(.gray)

                Text("编辑功能")
                    .font(.title2)
                    .foregroundColor(.white)

                Text("请先创建或选择一个项目")
                    .font(.subheadline)
                    .foregroundColor(.gray)

                NavigationLink(destination: ImagePickerView()) {
                    Text("开始创作")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.accentPink)
                        .cornerRadius(12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.backgroundPrimary)
            .navigationTitle("编辑")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    MainTabView()
        .preferredColorScheme(.dark)
}