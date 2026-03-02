import SwiftUI
import WatchKit
import HealthKit

@main
struct StepByStepDatingApp: App {
    // MARK: - Service Dependencies
    
    // Initialize all services at app level
    private let audioService = AudioCaptureService()
    private let locationService = LocationService()
    private let biometricService = BiometricService()
    private let storageManager = StorageManager()
    
    // Initialize RecordingManager with service dependencies
    private let recordingManager: RecordingManager
    
    // Initialize NavigationController with 4 prompts from AppConfiguration
    private let navigationController = NavigationController()
    
    init() {
        // Create RecordingManager with service dependencies
        // Requirement 17.2: Wire all services together
        recordingManager = RecordingManager(
            audioService: audioService,
            locationService: locationService,
            biometricService: biometricService
        )
    }
    
    var body: some Scene {
        WindowGroup {
            // Inject all dependencies into MainView
            MainView(
                audioService: audioService,
                locationService: locationService,
                biometricService: biometricService,
                recordingManager: recordingManager,
                storageManager: storageManager,
                navigationController: navigationController
            )
        }
    }
}
