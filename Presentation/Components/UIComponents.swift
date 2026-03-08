import SwiftUI

// MARK: - Primary Button
struct PrimaryButton: View {
    let title: String
    let icon: String?
    let action: (() -> Void)?

    init(title: String, icon: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action ?? {}) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.accentPink)
            .cornerRadius(12)
        }
    }
}

// MARK: - Secondary Button
struct SecondaryButton: View {
    let title: String
    let icon: String?
    let action: (() -> Void)?

    init(title: String, icon: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action ?? {}) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .fontWeight(.medium)
            }
            .foregroundColor(.textPrimary)
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.backgroundSecondary)
            .cornerRadius(12)
        }
    }
}

// MARK: - Icon Button
struct IconButton: View {
    let icon: String
    let color: Color
    let action: () -> Void

    init(icon: String, color: Color = .textPrimary, action: @escaping () -> Void) {
        self.icon = icon
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 44, height: 44)
                .background(Color.backgroundSecondary)
                .cornerRadius(22)
        }
    }
}

// MARK: - Card View
struct CardView<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding()
            .background(Color.backgroundSecondary)
            .cornerRadius(12)
    }
}

// MARK: - Empty State View
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 50))
                .foregroundColor(.gray)

            Text(title)
                .font(.title2)
                .foregroundColor(.textPrimary)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Loading View
struct LoadingView: View {
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .accentPink))

            Text(message)
                .font(.subheadline)
                .foregroundColor(.textSecondary)
        }
    }
}

// MARK: - Toast View
struct ToastView: View {
    let message: String
    let icon: String?

    init(message: String, icon: String? = nil) {
        self.message = message
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon)
                    .foregroundColor(.accentPink)
            }

            Text(message)
                .font(.subheadline)
                .foregroundColor(.textPrimary)
        }
        .padding()
        .background(Color.backgroundSecondary)
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Divider View
struct DividerView: View {
    var body: some View {
        Rectangle()
            .fill(Color.divider)
            .frame(height: 1)
    }
}

// MARK: - Badge View
struct BadgeView: View {
    let text: String
    let color: Color

    init(text: String, color: Color = .accentPink) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color)
            .cornerRadius(8)
    }
}

// MARK: - Section Header
struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.headline)
            .foregroundColor(.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews
#Preview {
    ZStack {
        Color.backgroundPrimary
            .ignoresSafeArea()

        VStack(spacing: 24) {
            PrimaryButton(title: "开始创作", icon: "sparkles")

            SecondaryButton(title: "我的项目", icon: "folder")

            HStack(spacing: 16) {
                IconButton(icon: "play.fill", color: .accentPink) {}
                IconButton(icon: "pause.fill", color: .accentBlue) {}
            }

            CardView {
                VStack {
                    Text("Card Title")
                        .font(.headline)
                    Text("Card content goes here")
                        .font(.subheadline)
                }
            }

            BadgeView(text: "推荐")
        }
        .padding()
    }
    .preferredColorScheme(.dark)
}