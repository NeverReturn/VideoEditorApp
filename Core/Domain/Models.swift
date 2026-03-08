import Foundation
import SwiftUI

// MARK: - Clip Model
struct Clip: Identifiable, Codable, Equatable {
    let id: UUID
    var imageData: Data
    var duration: TimeInterval
    var textOverlay: TextOverlay?
    var transition: TransitionType?
    var filter: FilterType?

    // Non-stored properties
    var displayOrder: Int = 0

    init(
        id: UUID = UUID(),
        imageData: Data,
        duration: TimeInterval = 3.0,
        textOverlay: TextOverlay? = nil,
        transition: TransitionType? = nil,
        filter: FilterType? = nil
    ) {
        self.id = id
        self.imageData = imageData
        self.duration = duration
        self.textOverlay = textOverlay
        self.transition = transition
        self.filter = filter
    }

    // Computed property to get UIImage
    var image: UIImage? {
        UIImage(data: imageData)
    }

    static func == (lhs: Clip, rhs: Clip) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Text Overlay Model
struct TextOverlay: Codable, Equatable {
    let id: UUID
    var text: String
    var font: TextFont
    var color: TextColor
    var animation: TextAnimation
    var position: TextPosition
    var fontSize: CGFloat

    init(
        id: UUID = UUID(),
        text: String,
        font: TextFont = .bold,
        color: TextColor = .white,
        animation: TextAnimation = .fadeIn,
        position: TextPosition = .center,
        fontSize: CGFloat = 24
    ) {
        self.id = id
        self.text = text
        self.font = font
        self.color = color
        self.animation = animation
        self.position = position
        self.fontSize = fontSize
    }
}

// MARK: - Text Font Options
enum TextFont: String, Codable, CaseIterable {
    case bold = "粗体"
    case italic = "斜体"
    case rounded = "圆角"
    case handwritten = "手写"

    var systemFont: Font {
        switch self {
        case .bold:
            return .system(size: 24, weight: .bold)
        case .italic:
            return .system(size: 24, weight: .regular).italic()
        case .rounded:
            return .system(size: 24, weight: .semibold, design: .rounded)
        case .handwritten:
            return .system(size: 24, weight: .regular, design: .serif)
        }
    }

    var uiFont: UIFont {
        switch self {
        case .bold:
            return .systemFont(ofSize: 24, weight: .bold)
        case .italic:
            return .italicSystemFont(ofSize: 24)
        case .rounded:
            let descriptor = UIFontDescriptor(name: ".SFUIDisplay", size: 24).withDesign(.rounded)
            return UIFont(descriptor: descriptor ?? UIFontDescriptor(), size: 24)
        case .handwritten:
            return .systemFont(ofSize: 24, weight: .regular)
        }
    }
}

// MARK: - Text Color Options
enum TextColor: String, Codable, CaseIterable {
    case white = "白色"
    case black = "黑色"
    case red = "红色"
    case blue = "蓝色"
    case yellow = "黄色"
    case green = "绿色"
    case purple = "紫色"
    case pink = "粉色"

    var color: Color {
        switch self {
        case .white: return .white
        case .black: return .black
        case .red: return .red
        case .blue: return .blue
        case .yellow: return .yellow
        case .green: return .green
        case .purple: return .purple
        case .pink: return .pink
        }
    }

    var uiColor: UIColor {
        switch self {
        case .white: return .white
        case .black: return .black
        case .red: return .systemRed
        case .blue: return .systemBlue
        case .yellow: return .systemYellow
        case .green: return .systemGreen
        case .purple: return .systemPurple
        case .pink: return .systemPink
        }
    }
}

// MARK: - Text Animation Options
enum TextAnimation: String, Codable, CaseIterable {
    case fadeIn = "淡入"
    case slideIn = "滑入"
    case bounce = "弹跳"
    case scale = "缩放"
    case none = "无"

    var icon: String {
        switch self {
        case .fadeIn: return "sunrise.fill"
        case .slideIn: return "arrow.right"
        case .bounce: return "arrow.up.arrow.down"
        case .scale: return "arrow.up.left.and.arrow.down.right"
        case .none: return "minus"
        }
    }
}

// MARK: - Text Position
enum TextPosition: String, Codable, CaseIterable {
    case top = "顶部"
    case center = "居中"
    case bottom = "底部"
    case custom = "自定义"

    var alignment: Alignment {
        switch self {
        case .top: return .top
        case .center: return .center
        case .bottom: return .bottom
        case .custom: return .center
        }
    }
}

// MARK: - Transition Types
enum TransitionType: String, Codable, CaseIterable, Identifiable {
    case dissolve = "溶解"
    case slide = "滑动"
    case zoom = "缩放"
    case wipe = "擦除"
    case push = "推送"
    case flip = "翻转"
    case fade = "淡入淡出"
    case cube = "立方体"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dissolve: return "sparkles"
        case .slide: return "arrow.right"
        case .zoom: return "plus.magnifyingglass"
        case .wipe: return "paintbrush.fill"
        case .push: return "arrow.forward"
        case .flip: return "arrow.triangle.2.circlepath"
        case .fade: return "sunrise"
        case .cube: return "cube"
        }
    }

    var duration: TimeInterval {
        return 0.5
    }
}

// MARK: - Filter Types
enum FilterType: String, Codable, CaseIterable, Identifiable {
    case none = "原图"
    case vivid = "鲜艳"
    case dramatic = "戏剧"
    case mono = "黑白"
    case noir = "黑色电影"
    case vintage = "复古"
    case warm = "暖色"
    case cool = "冷色"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .none: return "circle"
        case .vivid: return "sun.max.fill"
        case .dramatic: return "theatermasks.fill"
        case .mono: return "circle.lefthalf.filled"
        case .noir: return "moon.stars.fill"
        case .vintage: return "camera.filters"
        case .warm: return "flame.fill"
        case .cool: return "snowflake"
        }
    }
}

// MARK: - Export Configuration
enum Resolution: String, Codable, CaseIterable {
    case hd720 = "720p"
    case fullHD = "1080p"
    case uhd4K = "4K"

    var dimensions: CGSize {
        switch self {
        case .hd720:
            return CGSize(width: 720, height: 1280)
        case .fullHD:
            return CGSize(width: 1080, height: 1920)
        case .uhd4K:
            return CGSize(width: 2160, height: 3840)
        }
    }

    var description: String {
        switch self {
        case .hd720: return "更快"
        case .fullHD: return "推荐"
        case .uhd4K: return "最清晰"
        }
    }
}

enum FrameRate: Int, Codable, CaseIterable {
    case fps24 = 24
    case fps30 = 30
    case fps60 = 60

    var description: String {
        switch self {
        case .fps24: return "电影感"
        case .fps30: return "推荐"
        case .fps60: return "更流畅"
        }
    }
}

struct ExportConfig: Codable {
    var resolution: Resolution
    var frameRate: FrameRate
    var quality: Quality

    init(
        resolution: Resolution = .fullHD,
        frameRate: FrameRate = .fps30,
        quality: Quality = .high
    ) {
        self.resolution = resolution
        self.frameRate = frameRate
        self.quality = quality
    }
}

enum Quality: String, Codable, CaseIterable {
    case low = "低"
    case medium = "中"
    case high = "高"
}