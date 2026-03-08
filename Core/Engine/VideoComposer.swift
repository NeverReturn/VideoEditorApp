import Foundation
import AVFoundation
import CoreImage
import UIKit
import Combine

// MARK: - Video Composer Protocol
protocol VideoComposer {
    var progress: CurrentValueSubject<Double, Never> { get }
    var isExporting: Bool { get }

    func compose(clips: [Clip], config: ExportConfig) async throws -> URL
    func cancel()
}

// MARK: - Video Composer Implementation
class VideoComposerImpl: VideoComposer {
    let progress = CurrentValueSubject<Double, Never>(0)
    private(set) var isExporting = false

    private var writer: AVAssetWriter?
    private var writerInput: AVAssetWriterInput?
    private var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?
    private var isCancelled = false

    // MARK: - Composition
    func compose(clips: [Clip], config: ExportConfig) async throws -> URL {
        isExporting = true
        isCancelled = false
        progress.send(0)

        let outputURL = try createOutputURL()
        let size = config.resolution.dimensions
        let frameRate = config.frameRate.rawValue

        // Calculate total duration
        let totalDuration = clips.reduce(0.0) { $0 + $1.duration }

        // Create asset writer
        writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)

        // Video settings
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: size.width,
            AVVideoHeightKey: size.height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: config.quality.bitRate,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ]

        writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        writerInput?.expectsMediaDataInRealTime = false

        let sourcePixelBufferAttributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
            kCVPixelBufferWidthKey as String: size.width,
            kCVPixelBufferHeightKey as String: size.height,
            kCVPixelBufferCGImageCompatibilityKey as String: true
        ]

        pixelBufferAdaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: writerInput!,
            sourcePixelBufferAttributes: sourcePixelBufferAttributes
        )

        writer?.add(writerInput!)

        // Start writing
        writer?.startWriting()
        writer?.startSession(atSourceTime: CMTime.zero)

        // Render frames
        try await renderFrames(clips: clips, totalDuration: totalDuration, size: size, frameRate: frameRate)

        // Finalize
        try await finalize()

        isExporting = false
        return outputURL
    }

    private func renderFrames(
        clips: [Clip],
        totalDuration: TimeInterval,
        size: CGSize,
        frameRate: Int
    ) async throws {
        let totalFrames = Int(totalDuration * Double(frameRate))
        var frameCount: Int = 0
        let frameDuration = CMTime(seconds: 1.0 / Double(frameRate), preferredTimescale: 600)

        var currentTime: TimeInterval = 0
        var clipIndex = 0
        var clipStartTime: TimeInterval = 0
        var currentClip: Clip? = clips.first

        let context = CIContext()

        while frameCount < totalFrames && !isCancelled {
            // Find current clip
            while currentClip != nil && currentTime >= clipStartTime + (currentClip?.duration ?? 0) {
                clipStartTime += currentClip?.duration ?? 0
                clipIndex += 1
                currentClip = clipIndex < clips.count ? clips[clipIndex] : nil
            }

            guard let clip = currentClip,
                  let image = clip.image else {
                break
            }

            // Calculate progress within current clip
            let clipProgress = (currentTime - clipStartTime) / clip.duration
            let frameInTransition = clipIndex > 0 && clipProgress < 0.2 // 20% for transition

            // Render frame
            let frameImage = renderFrame(
                image: image,
                clip: clip,
                transition: frameInTransition ? clips[clipIndex - 1].transition : nil,
                previousImage: frameInTransition ? clips[clipIndex - 1].image : nil,
                progress: frameInTransition ? clipProgress / 0.2 : clipProgress,
                size: size,
                context: context
            )

            // Create pixel buffer
            guard let pixelBuffer = createPixelBuffer(from: frameImage, size: size) else {
                throw VideoComposerError.pixelBufferCreationFailed
            }

            // Append frame
            let presentationTime = CMTime(
                seconds: Double(frameCount) / Double(frameRate),
                preferredTimescale: 600
            )

            while writerInput?.isReadyForMoreMediaData == false {
                try await Task.sleep(nanoseconds: 10_000_000)
            }

            pixelBufferAdaptor?.append(pixelBuffer, withPresentationTime: presentationTime)

            frameCount += 1
            currentTime = Double(frameCount) / Double(frameRate)

            // Update progress
            let progress = Double(frameCount) / Double(totalFrames)
            await MainActor.run {
                self.progress.send(progress)
            }
        }
    }

    private func renderFrame(
        image: UIImage,
        clip: Clip,
        transition: TransitionType?,
        previousImage: UIImage?,
        progress: Double,
        size: CGSize,
        context: CIContext
    ) -> UIImage {
        // Convert to CIImage
        var ciImage = CIImage(image: image)

        // Apply filter if present
        if let filter = clip.filter, ciImage != nil {
            ciImage = applyFilter(filter, to: ciImage!)
        }

        // Apply transition if needed
        if let transition = transition,
           let previousImage = previousImage,
           let previousCI = CIImage(image: previousImage) {
            ciImage = applyTransition(
                type: transition,
                from: previousCI,
                to: ciImage!,
                progress: progress
            )
        }

        // Render to UIImage
        guard let finalCI = ciImage else { return image }
        let cgImage = context.createCGImage(finalCI, from: finalCI.extent)!
        return UIImage(cgImage: cgImage)
    }

    private func applyFilter(_ filter: FilterType, to image: CIImage) -> CIImage {
        var outputImage = image

        switch filter {
        case .none:
            break
        case .vivid:
            if let filter = CIFilter(name: "CIVibrance") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(1.0, forKey: kCIInputAmountKey)
                outputImage = filter.outputImage ?? outputImage
            }
            if let filter = CIFilter(name: "CISaturation") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(1.3, forKey: kCIInputAmountKey)
                outputImage = filter.outputImage ?? outputImage
            }
        case .dramatic:
            if let filter = CIFilter(name: "CIContrast") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(1.3, forKey: kCIInputContrastKey)
                outputImage = filter.outputImage ?? outputImage
            }
            if let filter = CIFilter(name: "CIVignette") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(0.5, forKey: kCIInputIntensityKey)
                filter.setValue(10, forKey: kCIInputRadiusKey)
                outputImage = filter.outputImage ?? outputImage
            }
        case .mono:
            if let filter = CIFilter(name: "CIPhotoEffectMono") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                outputImage = filter.outputImage ?? outputImage
            }
        case .noir:
            if let filter = CIFilter(name: "CIPhotoEffectNoir") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                outputImage = filter.outputImage ?? outputImage
            }
            if let filter = CIFilter(name: "CIContrast") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(1.2, forKey: kCIInputContrastKey)
                outputImage = filter.outputImage ?? outputImage
            }
        case .vintage:
            if let filter = CIFilter(name: "CISepiaTone") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(0.5, forKey: kCIInputIntensityKey)
                outputImage = filter.outputImage ?? outputImage
            }
        case .warm:
            if let filter = CIFilter(name: "CITemperatureAndTint") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(CIVector(x: 5000, y: 0), forKey: "inputNeutral")
                filter.setValue(CIVector(x: 6000, y: 0), forKey: "inputTargetNeutral")
                outputImage = filter.outputImage ?? outputImage
            }
        case .cool:
            if let filter = CIFilter(name: "CITemperatureAndTint") {
                filter.setValue(outputImage, forKey: kCIInputImageKey)
                filter.setValue(CIVector(x: 5000, y: 0), forKey: "inputNeutral")
                filter.setValue(CIVector(x: 4000, y: 0), forKey: "inputTargetNeutral")
                outputImage = filter.outputImage ?? outputImage
            }
        }

        return outputImage
    }

    private func applyTransition(
        type: TransitionType,
        from: CIImage,
        to: CIImage,
        progress: Double
    ) -> CIImage {
        switch type {
        case .dissolve:
            return applyDissolveTransition(from: from, to: to, progress: progress)
        case .slide:
            return applySlideTransition(from: from, to: to, progress: progress)
        case .zoom:
            return applyZoomTransition(from: from, to: to, progress: progress)
        case .wipe:
            return applyWipeTransition(from: from, to: to, progress: progress)
        case .push:
            return applyPushTransition(from: from, to: to, progress: progress)
        case .flip:
            return applyFlipTransition(from: from, to: to, progress: progress)
        case .fade:
            return applyFadeTransition(from: from, to: to, progress: progress)
        case .cube:
            return applyCubeTransition(from: from, to: to, progress: progress)
        }
    }

    private func applyDissolveTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        guard let filter = CIFilter(name: "CIBlendWithMask") else { return to }
        let mask = CIImage(color: CIColor(red: progress, green: progress, blue: progress))
        filter.setValue(from, forKey: kCIInputImageKey)
        filter.setValue(to, forKey: kCIInputBackgroundImageKey)
        filter.setValue(mask, forKey: kCIInputMaskImageKey)
        return filter.outputImage ?? to
    }

    private func applySlideTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        let extent = from.extent
        let width = extent.width

        // Slide from right to left
        let toTransform = CGAffineTransform(translationX: width * (1 - progress), y: 0)
        let fromTransform = CGAffineTransform(translationX: -width * progress, y: 0)

        let transformedTo = to.transformed(by: toTransform)
        let transformedFrom = from.transformed(by: fromTransform)

        // Compose images
        guard let filter = CIFilter(name: "CISourceOverCompositing") else { return transformedTo }
        filter.setValue(transformedTo, forKey: kCIInputImageKey)
        filter.setValue(transformedFrom, forKey: kCIInputBackgroundImageKey)
        return filter.outputImage ?? to
    }

    private func applyZoomTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        let scale = 1.0 + progress * 0.5

        // Scale up the previous image and fade out
        let transform = CGAffineTransform(scaleX: scale, y: scale)
        let scaledFrom = from.transformed(by: transform)

        return applyDissolveTransition(from: scaledFrom, to: to, progress: progress)
    }

    private func applyWipeTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        // Horizontal wipe
        guard let filter = CIFilter(name: "CIBlendWithMask") else { return to }
        let extent = from.extent

        // Create a gradient mask for the wipe effect
        let maskFilter = CIFilter(name: "CIStripesGenerator")
        maskFilter?.setValue(CIVector(x: 0, y: 0), forKey: "inputCenter")
        maskFilter?.setValue(CIVector(x: extent.width, y: 0), forKey: "inputSharpness")
        maskFilter?.setValue(NSNumber(value: 1.0), forKey: "inputWidth")

        let maskImage = CIImage(color: CIColor(red: progress, green: progress, blue: progress))
        filter.setValue(to, forKey: kCIInputImageKey)
        filter.setValue(from, forKey: kCIInputBackgroundImageKey)
        filter.setValue(maskImage, forKey: kCIInputMaskImageKey)
        return filter.outputImage ?? to
    }

    private func applyPushTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        let extent = from.extent
        let width = extent.width

        // Push from right
        let toTransform = CGAffineTransform(translationX: width * (1 - progress), y: 0)
        let fromTransform = CGAffineTransform(translationX: -width * progress, y: 0)

        let transformedTo = to.transformed(by: toTransform)

        // Crop the from image
        let croppedFrom = from.transformed(by: fromTransform).cropped(to: extent)

        guard let filter = CIFilter(name: "CISourceOverCompositing") else { return transformedTo }
        filter.setValue(transformedTo, forKey: kCIInputImageKey)
        filter.setValue(croppedFrom, forKey: kCIInputBackgroundImageKey)
        return filter.outputImage ?? to
    }

    private func applyFlipTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        // Simulate horizontal flip
        let angle = progress * .pi
        var transform = CGAffineTransform(scaleX: cos(angle), y: 1)
        transform = transform.translatedBy(x: from.extent.width * (0.5 - 0.5 * cos(angle)), y: 0)

        if progress < 0.5 {
            return from.transformed(by: transform)
        } else {
            let adjustedTransform = CGAffineTransform(scaleX: -cos(angle), y: 1)
            return to.transformed(by: adjustedTransform)
        }
    }

    private func applyFadeTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        // Simple crossfade with slight color adjustment
        let adjustedProgress = progress

        guard let filter = CIFilter(name: "CIColorMatrix") else { return to }
        filter.setValue(to, forKey: kCIInputImageKey)
        filter.setValue(CIVector(values: [1, 0, 0, 0], count: 4), forKey: "inputRVector")
        filter.setValue(CIVector(values: [0, 1, 0, 0], count: 4), forKey: "inputGVector")
        filter.setValue(CIVector(values: [0, 0, 1, 0], count: 4), forKey: "inputBVector")
        filter.setValue(CIVector(values: [0, 0, 0, adjustedProgress], count: 4), forKey: "inputAVector")
        filter.setValue(CIVector(values: [0, 0, 0, 0], count: 4), forKey: "inputBiasVector")

        let adjustedTo = filter.outputImage ?? to

        return applyDissolveTransition(from: from, to: adjustedTo, progress: progress)
    }

    private func applyCubeTransition(from: CIImage, to: CIImage, progress: Double) -> CIImage {
        // Simulate 3D cube rotation
        let angle = progress * .pi / 2
        let scale = cos(angle)

        if progress < 0.5 {
            let transform = CGAffineTransform(scaleX: scale, y: 1)
            return from.transformed(by: transform)
        } else {
            let adjustedScale = -cos(angle)
            let transform = CGAffineTransform(scaleX: adjustedScale, y: 1)
            return to.transformed(by: transform)
        }
    }

    private func createPixelBuffer(from image: UIImage, size: CGSize) -> CVPixelBuffer? {
        let options: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true
        ]

        var pixelBuffer: CVPixelBuffer?
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(size.width),
            Int(size.height),
            kCVPixelFormatType_32ARGB,
            options as CFDictionary,
            &pixelBuffer
        )

        guard status == kCVReturnSuccess, let buffer = pixelBuffer else {
            return nil
        }

        CVPixelBufferLockBaseAddress(buffer, [])
        let pixelData = CVPixelBufferGetBaseAddress(buffer)

        let rgbColorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: pixelData,
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: rgbColorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
        ) else {
            return nil
        }

        // Fill with black
        context.setFillColor(UIColor.black.cgColor)
        context.fill(CGRect(origin: .zero, size: size))

        // Draw image scaled to fit 9:16
        let imageAspect = image.size.width / image.size.height
        let targetAspect = size.width / size.height

        var drawRect: CGRect
        if imageAspect > targetAspect {
            // Image is wider, fit height
            let drawHeight = size.height
            let drawWidth = drawHeight * imageAspect
            drawRect = CGRect(
                x: (size.width - drawWidth) / 2,
                y: 0,
                width: drawWidth,
                height: drawHeight
            )
        } else {
            // Image is taller, fit width
            let drawWidth = size.width
            let drawHeight = drawWidth / imageAspect
            drawRect = CGRect(
                x: 0,
                y: (size.height - drawHeight) / 2,
                width: drawWidth,
                height: drawHeight
            )
        }

        if let cgImage = image.cgImage {
            context.interpolationQuality = .high
            context.draw(cgImage, in: drawRect)
        }

        CVPixelBufferUnlockBaseAddress(buffer, [])

        return buffer
    }

    private func createOutputURL() throws -> URL {
        let documentsPath = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyyMMdd_HHmmss"
        let fileName = "video_\(dateFormatter.string(from: Date())).mp4"

        let outputURL = documentsPath.appendingPathComponent(fileName)

        // Remove existing file if any
        try? FileManager.default.removeItem(at: outputURL)

        return outputURL
    }

    private func finalize() async throws {
        writerInput?.markAsFinished()

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            writer?.finishWriting { [weak self] in
                if let error = self?.writer?.error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    func cancel() {
        isCancelled = true
        writer?.cancelWriting()
        isExporting = false
        progress.send(0)
    }
}

// MARK: - Quality Extension
extension Quality {
    var bitRate: Int {
        switch self {
        case .low:
            return 2_000_000
        case .medium:
            return 5_000_000
        case .high:
            return 10_000_000
        }
    }
}

// MARK: - Errors
enum VideoComposerError: LocalizedError {
    case pixelBufferCreationFailed
    case writerCreationFailed
    case renderingFailed

    var errorDescription: String? {
        switch self {
        case .pixelBufferCreationFailed:
            return "Failed to create pixel buffer"
        case .writerCreationFailed:
            return "Failed to create video writer"
        case .renderingFailed:
            return "Failed to render video"
        }
    }
}