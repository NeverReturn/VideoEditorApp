import Foundation
import Vision
import UIKit
import CoreML

// MARK: - Image Analysis Result
struct ImageAnalysis: Codable {
    let id: UUID
    let sceneType: SceneType?
    let hasPeople: Bool
    let faceCount: Int
    let dominantColors: [ColorInfo]
    let brightness: Double
    let quality: ImageQuality
    let timestamp: Date

    init(
        id: UUID = UUID(),
        sceneType: SceneType? = nil,
        hasPeople: Bool = false,
        faceCount: Int = 0,
        dominantColors: [ColorInfo] = [],
        brightness: Double = 0.5,
        quality: ImageQuality = .medium
    ) {
        self.id = id
        self.sceneType = sceneType
        self.hasPeople = hasPeople
        self.faceCount = faceCount
        self.dominantColors = dominantColors
        self.brightness = brightness
        self.quality = quality
        self.timestamp = Date()
    }
}

enum SceneType: String, Codable, CaseIterable {
    case indoor = "室内"
    case outdoor = "室外"
    case landscape = "风景"
    case portrait = "人物"
    case food = "美食"
    case architecture = "建筑"
    case nature = "自然"
    case urban = "城市"
    case other = "其他"
}

struct ColorInfo: Codable {
    let red: Double
    let green: Double
    let blue: Double
    let percentage: Double

    var color: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: 1.0)
    }
}

enum ImageQuality: String, Codable {
    case low
    case medium
    case high
    case excellent
}

// MARK: - Smart Arranger Protocol
protocol SmartArranger {
    func analyze(_ image: UIImage) async -> ImageAnalysis
    func analyzeBatch(_ images: [UIImage]) async -> [ImageAnalysis]
    func suggestOrder(analyses: [ImageAnalysis]) -> [Int]
    func suggestTransitions(analyses: [ImageAnalysis]) -> [TransitionType]
}

// MARK: - Smart Arranger Implementation
class SmartArrangerImpl: SmartArranger {

    // MARK: - Single Image Analysis
    func analyze(_ image: UIImage) async -> ImageAnalysis {
        return await withCheckedContinuation { continuation in
            var analysis = ImageAnalysis()

            guard let cgImage = image.cgImage else {
                continuation.resume(returning: analysis)
                return
            }

            // Perform face detection
            let faceCount = detectFaces(in: cgImage)
            analysis = ImageAnalysis(
                sceneType: classifyScene(in: cgImage),
                hasPeople: faceCount > 0,
                faceCount: faceCount,
                dominantColors: extractDominantColors(from: image),
                brightness: calculateBrightness(of: image),
                quality: assessQuality(of: image)
            )

            continuation.resume(returning: analysis)
        }
    }

    // MARK: - Batch Analysis
    func analyzeBatch(_ images: [UIImage]) async -> [ImageAnalysis] {
        var analyses: [ImageAnalysis] = []

        for image in images {
            let analysis = await analyze(image)
            analyses.append(analysis)
        }

        return analyses
    }

    // MARK: - Smart Ordering
    func suggestOrder(analyses: [ImageAnalysis]) -> [Int] {
        guard !analyses.isEmpty else { return [] }

        var scores: [(index: Int, score: Double)] = []

        for (index, analysis) in analyses.enumerated() {
            var score = 0.0

            // Prefer alternating between people and non-people images
            if index > 0 {
                let prevAnalysis = analyses[index - 1]
                if analysis.hasPeople != prevAnalysis.hasPeople {
                    score += 10
                }
            }

            // Prefer gradual brightness changes
            if index > 0 {
                let prevBrightness = analyses[index - 1].brightness
                let brightnessDiff = abs(analysis.brightness - prevBrightness)
                score += (1 - brightnessDiff) * 5
            }

            // Prefer similar colors adjacent
            if index > 0 {
                let colorSimilarity = calculateColorSimilarity(
                    analysis.dominantColors,
                    analyses[index - 1].dominantColors
                )
                score += colorSimilarity * 3
            }

            // Quality bonus
            switch analysis.quality {
            case .excellent: score += 5
            case .high: score += 3
            case .medium: score += 1
            case .low: score += 0
            }

            scores.append((index, score))
        }

        // Sort by score (higher is better for continuation)
        // But we want to optimize the overall sequence
        let ordered = optimizeSequence(analyses: analyses)

        return ordered
    }

    private func optimizeSequence(analyses: [ImageAnalysis]) -> [Int] {
        // Greedy approach: start with brightest image, then alternate
        var remaining = Array(0..<analyses.count)
        var ordered: [Int] = []

        // Start with the highest quality image
        if let bestIndex = analyses.indices.max(by: { analyses[$0].quality.score < analyses[$1].quality.score }) {
            ordered.append(bestIndex)
            remaining.removeAll { $0 == bestIndex }
        }

        // Add remaining images, preferring variety
        while !remaining.isEmpty {
            let lastIndex = ordered.last!
            let lastAnalysis = analyses[lastIndex]

            // Find the best next image
            let nextIndex = remaining.min { a, b in
                let scoreA = transitionScore(from: lastAnalysis, to: analyses[a])
                let scoreB = transitionScore(from: lastAnalysis, to: analyses[b])
                return scoreA > scoreB // Higher score is better
            }!

            ordered.append(nextIndex)
            remaining.removeAll { $0 == nextIndex }
        }

        return ordered
    }

    private func transitionScore(from: ImageAnalysis, to: ImageAnalysis) -> Double {
        var score = 0.0

        // Prefer alternating between people and non-people
        if from.hasPeople != to.hasPeople {
            score += 10
        }

        // Prefer gradual brightness changes
        let brightnessDiff = abs(from.brightness - to.brightness)
        score += (1 - brightnessDiff) * 5

        // Prefer different scenes
        if from.sceneType != to.sceneType {
            score += 3
        }

        return score
    }

    // MARK: - Transition Suggestions
    func suggestTransitions(analyses: [ImageAnalysis]) -> [TransitionType] {
        var transitions: [TransitionType] = []

        for i in 1..<analyses.count {
            let prev = analyses[i - 1]
            let curr = analyses[i]

            let transition = suggestTransition(from: prev, to: curr)
            transitions.append(transition)
        }

        return transitions
    }

    private func suggestTransition(from: ImageAnalysis, to: ImageAnalysis) -> TransitionType {
        // Suggest transition based on content analysis

        // If both have people, use subtle dissolve
        if from.hasPeople && to.hasPeople {
            return .dissolve
        }

        // If transitioning from people to landscape or vice versa
        if from.hasPeople != to.hasPeople {
            return .slide
        }

        // If brightness change is significant, use fade
        let brightnessDiff = abs(from.brightness - to.brightness)
        if brightnessDiff > 0.5 {
            return .fade
        }

        // If colors are similar, use dissolve
        let colorSimilarity = calculateColorSimilarity(from.dominantColors, to.dominantColors)
        if colorSimilarity > 0.7 {
            return .dissolve
        }

        // Default to slide
        return .slide
    }

    // MARK: - Vision Framework Helpers
    private func detectFaces(in image: CGImage) -> Int {
        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])

        do {
            try handler.perform([request])
            return request.results?.count ?? 0
        } catch {
            return 0
        }
    }

    private func classifyScene(in image: CGImage) -> SceneType {
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])

        do {
            try handler.perform([request])

            if let observations = request.results {
                for observation in observations {
                    let identifier = observation.identifier.lowercased()

                    if identifier.contains("outdoor") || identifier.contains("outside") {
                        return .outdoor
                    }
                    if identifier.contains("indoor") || identifier.contains("inside") {
                        return .indoor
                    }
                    if identifier.contains("landscape") || identifier.contains("nature") {
                        return .landscape
                    }
                    if identifier.contains("food") {
                        return .food
                    }
                    if identifier.contains("building") || identifier.contains("architecture") {
                        return .architecture
                    }
                    if identifier.contains("person") || identifier.contains("people") {
                        return .portrait
                    }
                }
            }
        } catch {
            print("Scene classification error: \(error)")
        }

        return .other
    }

    // MARK: - Image Processing Helpers
    private func extractDominantColors(from image: UIImage, maxColors: Int = 3) -> [ColorInfo] {
        guard let cgImage = image.cgImage else { return [] }

        // Resize for faster processing
        let size = CGSize(width: 50, height: 50)
        let resized = resizeImage(image, to: size)
        guard let resizedCG = resized.cgImage else { return [] }

        let width = resizedCG.width
        let height = resizedCG.height

        guard let dataProvider = resizedCG.dataProvider,
              let data = dataProvider.data else { return [] }

        let ptr = CFDataGetBytePtr(data)
        let length = CFDataGetLength(data)

        var colorCounts: [String: Int] = [:]

        for i in stride(from: 0, to: length, by: 4) {
            let r = Int(ptr![i])
            let g = Int(ptr![i + 1])
            let b = Int(ptr![i + 2])

            // Quantize colors
            let qr = r / 32 * 32
            let qg = g / 32 * 32
            let qb = b / 32 * 32

            let key = "\(qr),\(qg),\(qb)"
            colorCounts[key, default: 0] += 1
        }

        let totalPixels = width * height
        let sortedColors = colorCounts.sorted { $0.value > $1.value }

        return sortedColors.prefix(maxColors).map { key, count in
            let components = key.split(separator: ",").map { Double($0) ?? 0 }
            return ColorInfo(
                red: components[0] / 255.0,
                green: components[1] / 255.0,
                blue: components[2] / 255.0,
                percentage: Double(count) / Double(totalPixels)
            )
        }
    }

    private func calculateBrightness(of image: UIImage) -> Double {
        guard let cgImage = image.cgImage else { return 0.5 }

        // Sample from resized image
        let resized = resizeImage(image, to: CGSize(width: 10, height: 10))
        guard let resizedCG = resized.cgImage,
              let dataProvider = resizedCG.dataProvider,
              let data = dataProvider.data else { return 0.5 }

        let ptr = CFDataGetBytePtr(data)!
        let length = CFDataGetLength(data)

        var totalBrightness = 0.0
        let pixelCount = length / 4

        for i in stride(from: 0, to: length, by: 4) {
            let r = Double(ptr[i])
            let g = Double(ptr[i + 1])
            let b = Double(ptr[i + 2])

            // Calculate luminance
            let luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            totalBrightness += luminance
        }

        return totalBrightness / Double(pixelCount)
    }

    private func assessQuality(of image: UIImage) -> ImageQuality {
        let width = image.size.width
        let height = image.size.height
        let pixelCount = width * height

        if pixelCount >= 8000000 { // 8MP+
            return .excellent
        } else if pixelCount >= 4000000 { // 4MP+
            return .high
        } else if pixelCount >= 1000000 { // 1MP+
            return .medium
        } else {
            return .low
        }
    }

    private func calculateColorSimilarity(_ colors1: [ColorInfo], _ colors2: [ColorInfo]) -> Double {
        guard !colors1.isEmpty && !colors2.isEmpty else { return 0 }

        var maxSimilarity = 0.0

        for c1 in colors1 {
            for c2 in colors2 {
                let distance = sqrt(
                    pow(c1.red - c2.red, 2) +
                    pow(c1.green - c2.green, 2) +
                    pow(c1.blue - c2.blue, 2)
                )
                let similarity = 1 - min(distance, 1)
                maxSimilarity = max(maxSimilarity, similarity)
            }
        }

        return maxSimilarity
    }

    private func resizeImage(_ image: UIImage, to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

// MARK: - ImageQuality Extension
extension ImageQuality {
    var score: Double {
        switch self {
        case .low: return 1
        case .medium: return 2
        case .high: return 3
        case .excellent: return 4
        }
    }
}