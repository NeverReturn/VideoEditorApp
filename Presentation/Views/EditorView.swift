import SwiftUI

// MARK: - Editor View
struct EditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var project: Project
    @State private var selectedClipIndex: Int?
    @State private var showingTextEditor = false
    @State private var showingTransitionPicker = false
    @State private var showingDurationPicker = false
    @State private var showingFilterPicker = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Preview Area
                    previewArea

                    // Timeline
                    timelineView

                    // Edit Options
                    editOptionsView
                }
            }
            .navigationTitle("编辑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .foregroundColor(.accentPink)
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showingTextEditor) {
                if let index = selectedClipIndex, index < project.clips.count {
                    TextEditorSheet(
                        textOverlay: $project.clips[index].textOverlay
                    )
                }
            }
            .sheet(isPresented: $showingTransitionPicker) {
                if let index = selectedClipIndex, index < project.clips.count {
                    TransitionPickerSheet(
                        selectedTransition: $project.clips[index].transition
                    )
                }
            }
            .sheet(isPresented: $showingDurationPicker) {
                if let index = selectedClipIndex, index < project.clips.count {
                    DurationPickerSheet(
                        duration: $project.clips[index].duration
                    )
                }
            }
            .sheet(isPresented: $showingFilterPicker) {
                if let index = selectedClipIndex, index < project.clips.count {
                    FilterPickerSheet(
                        selectedFilter: $project.clips[index].filter
                    )
                }
            }
        }
    }

    private var previewArea: some View {
        GeometryReader { geometry in
            ZStack {
                if let index = selectedClipIndex,
                   index >= 0, index < project.clips.count,
                   let image = project.clips[index].image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else {
                    Color.backgroundSecondary
                        .overlay(
                            Text("选择一个片段进行编辑")
                                .foregroundColor(.textSecondary)
                        )
                }

                // Text overlay preview
                if let index = selectedClipIndex,
                   index >= 0, index < project.clips.count,
                   let overlay = project.clips[index].textOverlay {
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
            }
        }
        .aspectRatio(9/16, contentMode: .fit)
        .background(Color.black)
        .cornerRadius(12)
        .padding()
    }

    private var timelineView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(project.clips.enumerated()), id: \.element.id) { index, clip in
                    TimelineThumbnail(
                        thumbnail: clip.image,
                        index: index + 1,
                        isSelected: selectedClipIndex == index,
                        onTap: {
                            selectedClipIndex = index
                        }
                    )
                }
            }
            .padding()
        }
        .frame(height: 100)
        .background(Color.backgroundSecondary)
    }

    private var editOptionsView: some View {
        VStack(spacing: 16) {
            Text("编辑选项")
                .font(.headline)
                .foregroundColor(.textPrimary)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                EditOptionButton(
                    icon: "textformat",
                    title: "文字",
                    subtitle: selectedClipIndex != nil && project.clips[selectedClipIndex!].textOverlay != nil ? "已添加" : "添加文字",
                    action: {
                        guard selectedClipIndex != nil else { return }
                        showingTextEditor = true
                    }
                )

                EditOptionButton(
                    icon: "sparkles",
                    title: "转场",
                    subtitle: selectedClipIndex != nil ? (project.clips[selectedClipIndex!].transition?.rawValue ?? "选择转场") : "选择转场",
                    action: {
                        guard selectedClipIndex != nil else { return }
                        showingTransitionPicker = true
                    }
                )

                EditOptionButton(
                    icon: "clock",
                    title: "时长",
                    subtitle: selectedClipIndex != nil ? "\(Int(project.clips[selectedClipIndex!].duration))秒" : "调整时长",
                    action: {
                        guard selectedClipIndex != nil else { return }
                        showingDurationPicker = true
                    }
                )

                EditOptionButton(
                    icon: "camera.filters",
                    title: "滤镜",
                    subtitle: selectedClipIndex != nil ? (project.clips[selectedClipIndex!].filter?.rawValue ?? "选择滤镜") : "选择滤镜",
                    action: {
                        guard selectedClipIndex != nil else { return }
                        showingFilterPicker = true
                    }
                )
            }
            .padding(.horizontal)
        }
        .padding()
        .background(Color.backgroundTertiary)
    }
}

// MARK: - Edit Option Button
struct EditOptionButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.accentPink)

                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.textPrimary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.backgroundSecondary)
            .cornerRadius(12)
        }
    }
}

// MARK: - Text Editor Sheet
struct TextEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var textOverlay: TextOverlay?

    @State private var text: String = ""
    @State private var selectedFont: TextFont = .bold
    @State private var selectedColor: TextColor = .white
    @State private var selectedAnimation: TextAnimation = .fadeIn
    @State private var selectedPosition: TextPosition = .center
    @State private var fontSize: CGFloat = 24

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Preview
                        ZStack {
                            Color.backgroundSecondary
                            Text(text.isEmpty ? "输入文字预览" : text)
                                .font(.system(size: fontSize, weight: .bold))
                                .foregroundColor(selectedColor.color)
                        }
                        .frame(height: 200)
                        .cornerRadius(12)
                        .padding()

                        // Text Input
                        VStack(alignment: .leading) {
                            Text("文字内容")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            TextField("输入文字...", text: $text)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        .padding(.horizontal)

                        // Font Style
                        VStack(alignment: .leading) {
                            Text("字体样式")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            HStack {
                                ForEach(TextFont.allCases, id: \.self) { font in
                                    Button {
                                        selectedFont = font
                                    } label: {
                                        Text(font.rawValue)
                                            .font(.subheadline)
                                            .padding(8)
                                            .background(selectedFont == font ? Color.accentPink : Color.backgroundSecondary)
                                            .foregroundColor(selectedFont == font ? .white : .textPrimary)
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)

                        // Text Color
                        VStack(alignment: .leading) {
                            Text("文字颜色")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            HStack {
                                ForEach(TextColor.allCases, id: \.self) { color in
                                    Button {
                                        selectedColor = color
                                    } label: {
                                        Circle()
                                            .fill(color.color)
                                            .frame(width: 32, height: 32)
                                            .overlay(
                                                Circle()
                                                    .stroke(selectedColor == color ? Color.white : Color.clear, lineWidth: 2)
                                            )
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)

                        // Animation
                        VStack(alignment: .leading) {
                            Text("动画效果")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            HStack {
                                ForEach(TextAnimation.allCases, id: \.self) { animation in
                                    Button {
                                        selectedAnimation = animation
                                    } label: {
                                        VStack {
                                            Image(systemName: animation.icon)
                                            Text(animation.rawValue)
                                                .font(.caption)
                                        }
                                        .padding(8)
                                        .background(selectedAnimation == animation ? Color.accentPink : Color.backgroundSecondary)
                                        .foregroundColor(selectedAnimation == animation ? .white : .textPrimary)
                                        .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)

                        // Position
                        VStack(alignment: .leading) {
                            Text("位置")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            Picker("Position", selection: $selectedPosition) {
                                ForEach(TextPosition.allCases, id: \.self) { position in
                                    Text(position.rawValue).tag(position)
                                }
                            }
                            .pickerStyle(SegmentedPickerStyle())
                        }
                        .padding(.horizontal)

                        // Font Size
                        VStack(alignment: .leading) {
                            Text("字体大小: \(Int(fontSize))")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            Slider(value: $fontSize, in: 12...48, step: 2)
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom)
                }
            }
            .navigationTitle("文字编辑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("确定") {
                        if text.isEmpty {
                            textOverlay = nil
                        } else {
                            textOverlay = TextOverlay(
                                text: text,
                                font: selectedFont,
                                color: selectedColor,
                                animation: selectedAnimation,
                                position: selectedPosition,
                                fontSize: fontSize
                            )
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let overlay = textOverlay {
                    text = overlay.text
                    selectedFont = overlay.font
                    selectedColor = overlay.color
                    selectedAnimation = overlay.animation
                    selectedPosition = overlay.position
                    fontSize = overlay.fontSize
                }
            }
        }
    }
}

// MARK: - Transition Picker Sheet
struct TransitionPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedTransition: TransitionType?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Smart Recommendations
                        VStack(alignment: .leading) {
                            Text("智能推荐 ⭐️")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            HStack {
                                ForEach([TransitionType.dissolve, .slide], id: \.self) { transition in
                                    transitionButton(transition, isRecommended: true)
                                }
                            }
                        }
                        .padding(.horizontal)

                        // All Transitions
                        VStack(alignment: .leading) {
                            Text("全部效果")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 12) {
                                ForEach(TransitionType.allCases) { transition in
                                    transitionButton(transition)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding()
                }
            }
            .navigationTitle("选择转场效果")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func transitionButton(_ transition: TransitionType, isRecommended: Bool = false) -> some View {
        Button {
            selectedTransition = transition
            dismiss()
        } label: {
            VStack {
                Image(systemName: transition.icon)
                    .font(.title2)
                Text(transition.rawValue)
                    .font(.caption)
                if isRecommended {
                    Text("推荐")
                        .font(.caption2)
                        .foregroundColor(.accentPink)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(selectedTransition == transition ? Color.accentPink : Color.backgroundSecondary)
            .foregroundColor(selectedTransition == transition ? .white : .textPrimary)
            .cornerRadius(12)
        }
    }
}

// MARK: - Duration Picker Sheet
struct DurationPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var duration: TimeInterval

    @State private var selectedDuration: TimeInterval = 3.0

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                VStack(spacing: 32) {
                    Text("每张图片显示时长")
                        .font(.headline)
                        .foregroundColor(.textPrimary)

                    Text("\(Int(selectedDuration)) 秒")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.accentPink)

                    Slider(value: $selectedDuration, in: 1...10, step: 0.5)
                        .padding(.horizontal)

                    // Quick presets
                    HStack(spacing: 16) {
                        durationPresetButton(1, label: "1秒")
                        durationPresetButton(2, label: "2秒")
                        durationPresetButton(3, label: "3秒")
                        durationPresetButton(5, label: "5秒")
                        durationPresetButton(7, label: "7秒")
                        durationPresetButton(10, label: "10秒")
                    }

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("调整时长")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("确定") {
                        duration = selectedDuration
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                selectedDuration = duration
            }
        }
    }

    private func durationPresetButton(_ seconds: TimeInterval, label: String) -> some View {
        Button {
            selectedDuration = seconds
        } label: {
            Text(label)
                .font(.subheadline)
                .padding(12)
                .background(selectedDuration == seconds ? Color.accentPink : Color.backgroundSecondary)
                .foregroundColor(selectedDuration == seconds ? .white : .textPrimary)
                .cornerRadius(8)
        }
    }
}

// MARK: - Filter Picker Sheet
struct FilterPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedFilter: FilterType?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        ForEach(FilterType.allCases) { filter in
                            Button {
                                selectedFilter = filter == .none ? nil : filter
                                dismiss()
                            } label: {
                                VStack {
                                    Image(systemName: filter.icon)
                                        .font(.title2)
                                    Text(filter.rawValue)
                                        .font(.caption)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background((selectedFilter ?? .none) == filter ? Color.accentPink : Color.backgroundSecondary)
                                .foregroundColor((selectedFilter ?? .none) == filter ? .white : .textPrimary)
                                .cornerRadius(12)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("选择滤镜")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview
#Preview {
    EditorView(project: .constant(Project(name: "Test", clips: [
        Clip(imageData: Data(), duration: 3.0)
    ])))
    .preferredColorScheme(.dark)
}