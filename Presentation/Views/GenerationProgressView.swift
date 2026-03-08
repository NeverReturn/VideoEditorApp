import SwiftUI

// MARK: - Generation Progress View
struct GenerationProgressView: View {
    let progress: Double
    let status: String

    var body: some View {
        ZStack {
            Color.backgroundPrimary
                .ignoresSafeArea()

            VStack(spacing: 32) {
                // Animation
                ZStack {
                    Circle()
                        .stroke(Color.backgroundTertiary, lineWidth: 8)
                        .frame(width: 120, height: 120)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            Color.accentPink,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 120, height: 120)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut, value: progress)

                    Image(systemName: "video.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.accentPink)
                }

                // Status text
                VStack(spacing: 8) {
                    Text(status)
                        .font(.headline)
                        .foregroundColor(.textPrimary)

                    Text("\(Int(progress * 100))%")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.accentPink)
                }

                // Progress details
                VStack(alignment: .leading, spacing: 8) {
                    ProgressDetailRow(
                        icon: "eye.fill",
                        text: "分析图片内容",
                        isCompleted: progress > 0.3
                    )
                    ProgressDetailRow(
                        icon: "slider.horizontal.3",
                        text: "智能编排顺序",
                        isCompleted: progress > 0.5
                    )
                    ProgressDetailRow(
                        icon: "sparkles",
                        text: "选择最佳过渡",
                        isCompleted: progress > 0.7
                    )
                    ProgressDetailRow(
                        icon: "checkmark.circle.fill",
                        text: "创建时间线",
                        isCompleted: progress >= 1.0
                    )
                }
                .padding()
                .background(Color.backgroundSecondary)
                .cornerRadius(12)
                .padding(.horizontal, 32)
            }
        }
    }
}

struct ProgressDetailRow: View {
    let icon: String
    let text: String
    let isCompleted: Bool

    var body: some View {
        HStack {
            Image(systemName: isCompleted ? "checkmark.circle.fill" : icon)
                .foregroundColor(isCompleted ? .accentGreen : .textSecondary)
                .frame(width: 24)

            Text(text)
                .font(.subheadline)
                .foregroundColor(isCompleted ? .textPrimary : .textSecondary)

            Spacer()
        }
    }
}

// MARK: - Preview
#Preview {
    GenerationProgressView(progress: 0.45, status: "正在智能编排...")
        .preferredColorScheme(.dark)
}