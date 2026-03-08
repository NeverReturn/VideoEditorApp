import SwiftUI
import Combine

@MainActor
class DIContainer: ObservableObject {
    // Services
    let mediaImportService: MediaImportService
    let imageProcessingService: ImageProcessingService
    let projectRepository: ProjectRepository
    let videoComposer: VideoComposer
    let smartArranger: SmartArranger

    // View Models
    @Published var currentProject: Project?

    init() {
        // Initialize services
        self.mediaImportService = MediaImportServiceImpl()
        self.imageProcessingService = ImageProcessingServiceImpl()
        self.projectRepository = ProjectRepositoryImpl()
        self.videoComposer = VideoComposerImpl()
        self.smartArranger = SmartArrangerImpl()
    }

    // Factory methods for View Models
    func makeHomeViewModel() -> HomeViewModel {
        HomeViewModel()
    }
}