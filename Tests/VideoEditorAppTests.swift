import XCTest
@testable import VideoEditorApp

final class VideoEditorAppTests: XCTestCase {

    // MARK: - Model Tests

    func testClipInitialization() {
        let image = UIImage()
        let imageData = image.pngData() ?? Data()

        let clip = Clip(
            imageData: imageData,
            duration: 3.0
        )

        XCTAssertEqual(clip.duration, 3.0)
        XCTAssertNotNil(clip.id)
        XCTAssertNil(clip.transition)
        XCTAssertNil(clip.textOverlay)
        XCTAssertNil(clip.filter)
    }

    func testProjectInitialization() {
        let project = Project(name: "Test Project")

        XCTAssertEqual(project.name, "Test Project")
        XCTAssertEqual(project.clips.count, 0)
        XCTAssertEqual(project.totalDuration, 0)
        XCTAssertEqual(project.imageCount, 0)
    }

    func testProjectTotalDuration() {
        let clip1 = Clip(imageData: Data(), duration: 3.0)
        let clip2 = Clip(imageData: Data(), duration: 5.0)
        let clip3 = Clip(imageData: Data(), duration: 2.0)

        let project = Project(name: "Test", clips: [clip1, clip2, clip3])

        XCTAssertEqual(project.totalDuration, 10.0)
        XCTAssertEqual(project.imageCount, 3)
    }

    func testTextOverlayInitialization() {
        let overlay = TextOverlay(
            text: "Hello World",
            font: .bold,
            color: .white,
            animation: .fadeIn,
            position: .center,
            fontSize: 24
        )

        XCTAssertEqual(overlay.text, "Hello World")
        XCTAssertEqual(overlay.font, .bold)
        XCTAssertEqual(overlay.color, .white)
        XCTAssertEqual(overlay.animation, .fadeIn)
        XCTAssertEqual(overlay.position, .center)
        XCTAssertEqual(overlay.fontSize, 24)
    }

    func testTransitionTypes() {
        let allTransitions = TransitionType.allCases

        XCTAssertEqual(allTransitions.count, 8)
        XCTAssertTrue(allTransitions.contains(.dissolve))
        XCTAssertTrue(allTransitions.contains(.slide))
        XCTAssertTrue(allTransitions.contains(.zoom))
    }

    func testResolutionDimensions() {
        XCTAssertEqual(Resolution.hd720.dimensions, CGSize(width: 720, height: 1280))
        XCTAssertEqual(Resolution.fullHD.dimensions, CGSize(width: 1080, height: 1920))
        XCTAssertEqual(Resolution.uhd4K.dimensions, CGSize(width: 2160, height: 3840))
    }

    // MARK: - Timeline Manager Tests

    func testTimelineManagerAddClips() {
        let manager = TimelineManager()

        let clip1 = Clip(imageData: Data(), duration: 3.0)
        let clip2 = Clip(imageData: Data(), duration: 5.0)

        manager.addClip(clip1)
        manager.addClip(clip2)

        XCTAssertEqual(manager.clips.count, 2)
        XCTAssertEqual(manager.totalDuration, 8.0)
    }

    func testTimelineManagerRemoveClip() {
        let manager = TimelineManager()

        let clip1 = Clip(imageData: Data(), duration: 3.0)
        let clip2 = Clip(imageData: Data(), duration: 5.0)

        manager.addClip(clip1)
        manager.addClip(clip2)
        manager.removeClip(at: 0)

        XCTAssertEqual(manager.clips.count, 1)
        XCTAssertEqual(manager.totalDuration, 5.0)
    }

    func testTimelineManagerReorderClips() {
        let manager = TimelineManager()

        let clip1 = Clip(imageData: Data(), duration: 3.0)
        let clip2 = Clip(imageData: Data(), duration: 5.0)
        let clip3 = Clip(imageData: Data(), duration: 2.0)

        manager.addClip(clip1)
        manager.addClip(clip2)
        manager.addClip(clip3)

        // Reorder: move first to last
        manager.reorderClips(from: IndexSet(integer: 0), to: 3)

        XCTAssertEqual(manager.clips.count, 3)
        // After reorder, the order should be [clip2, clip3, clip1]
    }

    func testTimelineManagerApplyTransition() {
        let manager = TimelineManager()

        let clip = Clip(imageData: Data(), duration: 3.0)
        manager.addClip(clip)

        manager.applyTransition(.dissolve, toClipAt: 0)

        XCTAssertEqual(manager.clips[0].transition, .dissolve)
    }

    func testTimelineManagerUpdateDuration() {
        let manager = TimelineManager()

        let clip = Clip(imageData: Data(), duration: 3.0)
        manager.addClip(clip)

        manager.updateDuration(5.0, forClipAt: 0)

        XCTAssertEqual(manager.clips[0].duration, 5.0)
        XCTAssertEqual(manager.totalDuration, 5.0)
    }

    // MARK: - Export Config Tests

    func testExportConfigDefaults() {
        let config = ExportConfig()

        XCTAssertEqual(config.resolution, .fullHD)
        XCTAssertEqual(config.frameRate, .fps30)
        XCTAssertEqual(config.quality, .high)
    }

    // MARK: - Smart Arranger Tests

    func testSmartArrangerSuggestOrder() {
        let arranger = SmartArrangerImpl()

        let analyses = [
            ImageAnalysis(brightness: 0.3, quality: .high),
            ImageAnalysis(brightness: 0.8, quality: .medium),
            ImageAnalysis(brightness: 0.5, quality: .excellent)
        ]

        let suggestedOrder = arranger.suggestOrder(analyses: analyses)

        XCTAssertEqual(suggestedOrder.count, analyses.count)
        // Check that all indices are present
        let sortedOrder = suggestedOrder.sorted()
        XCTAssertEqual(sortedOrder, [0, 1, 2])
    }

    func testSmartArrangerSuggestTransitions() {
        let arranger = SmartArrangerImpl()

        let analyses = [
            ImageAnalysis(hasPeople: true),
            ImageAnalysis(hasPeople: false),
            ImageAnalysis(hasPeople: true)
        ]

        let transitions = arranger.suggestTransitions(analyses: analyses)

        XCTAssertEqual(transitions.count, 2) // n-1 transitions for n clips
    }
}