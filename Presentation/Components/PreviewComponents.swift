import SwiftUI

// MARK: - Video Preview Player
struct VideoPreviewPlayer: View {
    let images: [UIImage]
    let currentIndex: Int
    let isPlaying: Bool
    let textOverlay: TextOverlay?

    @State private var displayedImage: UIImage?
    @State private var animationProgress: Double = 0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black

                if let image = displayedImage ?? images.first {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                // Text overlay
                if let overlay = textOverlay {
                    textOverlayView(overlay)
                }

                // Play button
                if !isPlaying && !images.isEmpty {
                    playButtonOverlay
                }
            }
        }
        .aspectRatio(9/16, contentMode: .fit)
        .cornerRadius(12)
        .onChange(of: currentIndex) { newIndex in
            if newIndex >= 0, newIndex < images.count {
                displayedImage = images[newIndex]
            }
        }
    }

    private func textOverlayView(_ overlay: TextOverlay) -> some View {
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

    private var playButtonOverlay: some View {
        Image(systemName: "play.circle.fill")
            .font(.system(size: 60))
            .foregroundColor(.white.opacity(0.8))
    }
}

// MARK: - Timeline Scrubber
struct TimelineScrubber: View {
    @Binding var progress: Double
    let duration: TimeInterval
    let onSeek: (TimeInterval) -> Void

    @State private var isDragging = false

    var body: some View {
        VStack(spacing: 4) {
            // Time labels
            HStack {
                Text(formatTime(progress * duration))
                    .font(.caption)
                    .foregroundColor(.textSecondary)

                Spacer()

                Text(formatTime(duration))
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }

            // Slider
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Track
                    Rectangle()
                        .fill(Color.backgroundTertiary)
                        .frame(height: 4)
                        .cornerRadius(2)

                    // Progress
                    Rectangle()
                        .fill(Color.accentPink)
                        .frame(width: geometry.size.width * CGFloat(progress), height: 4)
                        .cornerRadius(2)

                    // Handle
                    Circle()
                        .fill(Color.white)
                        .frame(width: 16, height: 16)
                        .offset(x: geometry.size.width * CGFloat(progress) - 8)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    isDragging = true
                                    let newProgress = max(0, min(1, value.location.x / geometry.size.width))
                                    progress = newProgress
                                }
                                .onEnded { _ in
                                    isDragging = false
                                    onSeek(progress * duration)
                                }
                        )
                }
            }
            .frame(height: 20)
        }
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let totalSeconds = Int(time)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - Clip Thumbnail Strip
struct ClipThumbnailStrip: View {
    let clips: [Clip]
    @Binding var selectedIndex: Int
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(clips.enumerated()), id: \.element.id) { index, clip in
                    ClipThumbnailCell(
                        clip: clip,
                        index: index,
                        isSelected: selectedIndex == index,
                        onTap: {
                            selectedIndex = index
                            onSelect(index)
                        }
                    )
                }
            }
            .padding(.horizontal)
        }
    }
}

struct ClipThumbnailCell: View {
    let clip: Clip
    let index: Int
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if let image = clip.image {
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
                VStack {
                    HStack {
                        Text("\(index + 1)")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .padding(4)
                            .background(Color.accentPink)
                            .clipShape(Circle())

                        Spacer()
                    }
                    Spacer()

                    if clip.transition != nil {
                        HStack {
                            Spacer()
                            Image(systemName: "sparkles")
                                .font(.caption2)
                                .foregroundColor(.accentPink)
                                .padding(4)
                        }
                    }
                }
            )
        }
    }
}

// MARK: - Previews
#Preview {
    ZStack {
        Color.backgroundPrimary
            .ignoresSafeArea()

        VStack {
            VideoPreviewPlayer(
                images: [],
                currentIndex: 0,
                isPlaying: false,
                textOverlay: nil
            )
            .frame(height: 400)

            TimelineScrubber(
                progress: .constant(0.3),
                duration: 15.0,
                onSeek: { _ in }
            )
            .padding()
        }
    }
    .preferredColorScheme(.dark)
}