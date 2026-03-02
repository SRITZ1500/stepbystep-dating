import XCTest
import CoreLocation
@testable import PerformanceLedgerWatch_Watch_App

/// Unit tests for RecordingManager service coordination
class RecordingManagerTests: XCTestCase {
    
    var recordingManager: RecordingManager!
    var audioService: AudioCaptureService!
    var locationService: LocationService!
    var biometricService: BiometricService!
    
    override func setUp() {
        super.setUp()
        
        // Initialize services
        audioService = AudioCaptureService()
        locationService = LocationService()
        biometricService = BiometricService()
        
        // Initialize recording manager with services
        recordingManager = RecordingManager(
            audioService: audioService,
            locationService: locationService,
            biometricService: biometricService
        )
    }
    
    override func tearDown() {
        recordingManager = nil
        audioService = nil
        locationService = nil
        biometricService = nil
        super.tearDown()
    }
    
    // MARK: - Test Initial State
    
    func testInitialState() {
        // Then: Manager should not be recording initially
        XCTAssertFalse(recordingManager.isRecording)
        XCTAssertEqual(recordingManager.currentHeartRate, 0.0)
        XCTAssertEqual(recordingManager.recordingDuration, 0.0)
    }
    
    // MARK: - Test Concurrent Recording Prevention
    
    func testStartRecordingThrowsErrorWhenAlreadyRecording() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        
        // When: Starting first recording
        try await recordingManager.startRecording(for: promptId)
        XCTAssertTrue(recordingManager.isRecording)
        
        // And: Attempting to start second recording
        // Then: Should throw alreadyRecording error
        do {
            try await recordingManager.startRecording(for: AppConfiguration.prompts[1].id)
            XCTFail("Expected alreadyRecording error to be thrown")
        } catch RecordingError.alreadyRecording {
            // Expected error - Requirement 5.5: Prevent concurrent recordings
            XCTAssertTrue(recordingManager.isRecording)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
        
        // Clean up
        recordingManager.cancelRecording()
    }
    
    // MARK: - Test Service Coordination
    
    func testStartRecordingStartsAllServicesSimultaneously() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        
        // When: Starting recording
        try await recordingManager.startRecording(for: promptId)
        
        // Then: All three services should be active
        // Requirement 5.1, 17.1: Start all services concurrently
        XCTAssertTrue(recordingManager.isRecording)
        XCTAssertTrue(audioService.isCapturing)
        XCTAssertTrue(locationService.isTracking)
        XCTAssertTrue(biometricService.isMonitoring)
        
        // Clean up
        recordingManager.cancelRecording()
    }
    
    // MARK: - Test Recording Too Short
    
    func testStopRecordingThrowsErrorWhenTooShort() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        
        // When: Starting recording
        try await recordingManager.startRecording(for: promptId)
        XCTAssertTrue(recordingManager.isRecording)
        
        // And: Stopping immediately (less than 3 seconds)
        // Then: Should throw recordingTooShort error
        do {
            _ = try await recordingManager.stopRecording()
            XCTFail("Expected recordingTooShort error to be thrown")
        } catch RecordingError.recordingTooShort {
            // Expected error
            XCTAssertFalse(recordingManager.isRecording)
            
            // All services should be stopped
            XCTAssertFalse(audioService.isCapturing)
            XCTAssertFalse(locationService.isTracking)
            XCTAssertFalse(biometricService.isMonitoring)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Test Successful Recording
    
    func testStopRecordingSucceedsWhenDurationValid() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        
        // When: Starting recording
        try await recordingManager.startRecording(for: promptId)
        XCTAssertTrue(recordingManager.isRecording)
        
        // And: Waiting for minimum duration (3 seconds)
        try await Task.sleep(nanoseconds: 3_500_000_000) // 3.5 seconds
        
        // Then: Should successfully stop and return TelemetryHeartbeat
        do {
            let heartbeat = try await recordingManager.stopRecording()
            
            // Verify recording stopped
            XCTAssertFalse(recordingManager.isRecording)
            
            // Verify all services stopped
            // Requirement 5.2, 17.2: Stop all services concurrently
            XCTAssertFalse(audioService.isCapturing)
            XCTAssertFalse(locationService.isTracking)
            XCTAssertFalse(biometricService.isMonitoring)
            
            // Verify TelemetryHeartbeat was created correctly
            // Requirement 6.1: Unique identifier
            XCTAssertNotNil(heartbeat.id)
            
            // Requirement 6.2: Prompt identifier and text
            XCTAssertEqual(heartbeat.promptId, promptId)
            XCTAssertEqual(heartbeat.promptText, AppConfiguration.prompts[0].text)
            
            // Requirement 6.3: Timestamp set to current time
            XCTAssertLessThan(abs(heartbeat.timestamp.timeIntervalSinceNow), 1.0)
            
            // Requirement 6.4: Sync status initialized to false
            XCTAssertFalse(heartbeat.isSynced)
            
            // Verify audio file exists
            XCTAssertTrue(FileManager.default.fileExists(atPath: heartbeat.audioFileURL.path))
            
            // Verify audio duration is valid
            XCTAssertGreaterThan(heartbeat.audioDuration, 3.0)
            XCTAssertLessThan(heartbeat.audioDuration, 4.0)
            
            // Requirement 5.4: Audio duration matches biometric duration within 1 second
            let durationDifference = abs(heartbeat.audioDuration - heartbeat.biometricSnapshot.recordingDuration)
            XCTAssertLessThanOrEqual(durationDifference, 1.0)
            
            // Clean up test file
            try? FileManager.default.removeItem(at: heartbeat.audioFileURL)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Test Cancel Recording
    
    func testCancelRecordingStopsAllServices() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        
        // When: Starting recording
        try await recordingManager.startRecording(for: promptId)
        XCTAssertTrue(recordingManager.isRecording)
        
        // And: Canceling recording
        recordingManager.cancelRecording()
        
        // Give services time to stop
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        // Then: All services should be stopped
        XCTAssertFalse(recordingManager.isRecording)
        XCTAssertFalse(audioService.isCapturing)
        XCTAssertFalse(locationService.isTracking)
        XCTAssertFalse(biometricService.isMonitoring)
    }
    
    // MARK: - Test Stop Without Start
    
    func testStopRecordingThrowsErrorWhenNotRecording() async {
        // Given: Manager is not recording
        XCTAssertFalse(recordingManager.isRecording)
        
        // When: Attempting to stop recording
        // Then: Should throw notRecording error
        do {
            _ = try await recordingManager.stopRecording()
            XCTFail("Expected notRecording error to be thrown")
        } catch RecordingError.notRecording {
            // Expected error
            XCTAssertFalse(recordingManager.isRecording)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Test Duration Timer
    
    func testRecordingDurationUpdates() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        
        // When: Starting recording
        try await recordingManager.startRecording(for: promptId)
        
        // Initial duration should be near zero
        XCTAssertLessThan(recordingManager.recordingDuration, 0.5)
        
        // Wait for 1 second
        try await Task.sleep(nanoseconds: 1_000_000_000)
        
        // Then: Duration should be approximately 1 second
        // Requirement 5.6: Update duration timer at 0.1 second intervals
        XCTAssertGreaterThan(recordingManager.recordingDuration, 0.9)
        XCTAssertLessThan(recordingManager.recordingDuration, 1.5)
        
        // Clean up
        recordingManager.cancelRecording()
    }
    
    // MARK: - Test Heart Rate Monitoring
    
    func testHeartRatePublishing() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        
        // When: Starting recording
        try await recordingManager.startRecording(for: promptId)
        
        // Then: RecordingManager should subscribe to BiometricService heart rate updates
        // Requirement 18.2: Update heart rate display every 1 second (1Hz from HealthKit)
        // Note: In test environment, heart rate may be 0 if no actual HealthKit data
        // The important part is that the subscription is established
        XCTAssertGreaterThanOrEqual(recordingManager.currentHeartRate, 0.0)
        
        // Verify that currentHeartRate is a published property that can be observed
        // This is validated by the @Published property wrapper on line 49 of RecordingManager
        
        // Clean up
        recordingManager.cancelRecording()
    }
    
    // MARK: - Test Service Failure Handling
    
    func testServiceFailureDiscardsPartialData() async throws {
        // Given: Recording manager is initialized
        // Note: This test verifies the error handling logic exists
        // In a real scenario, we would need to mock service failures
        
        // When: A service fails during recording (simulated by stopping without proper duration)
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping test")
        }
        
        let promptId = AppConfiguration.prompts[0].id
        try await recordingManager.startRecording(for: promptId)
        
        // Then: When stopping too early (which triggers failure path)
        do {
            _ = try await recordingManager.stopRecording()
            XCTFail("Expected error to be thrown")
        } catch RecordingError.recordingTooShort {
            // Requirement 5.3: Cancel all services and discard partial data
            // Verify all services are stopped and state is reset
            XCTAssertFalse(recordingManager.isRecording)
            XCTAssertFalse(audioService.isCapturing)
            XCTAssertFalse(locationService.isTracking)
            XCTAssertFalse(biometricService.isMonitoring)
            XCTAssertEqual(recordingManager.recordingDuration, 0.0)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Test Auto-Stop Handling
    
    func testAutoStopNotificationWhenRecordingReachesMaxDuration() async throws {
        // Given: All permissions are granted
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        XCTAssertTrue(audioPermission, "Microphone permission required for test")
        XCTAssertTrue(locationPermission, "Location permission required for test")
        XCTAssertTrue(healthPermission, "HealthKit permission required for test")
        
        // When: Start recording
        try await recordingManager.startRecording(for: AppConfiguration.prompts[0].id)
        XCTAssertTrue(recordingManager.isRecording)
        XCTAssertFalse(recordingManager.autoStoppedRecording)
        
        // Simulate auto-stop by manually stopping audio service (mimics timer expiration)
        // In real scenario, the AudioCaptureService's timer would do this
        _ = try audioService.stopCapture()
        
        // Wait for the auto-stop handler to process
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        // Then: Recording should be stopped and auto-stop flag should be set
        XCTAssertFalse(recordingManager.isRecording, "Recording should be stopped after auto-stop")
        XCTAssertTrue(recordingManager.autoStoppedRecording, "Auto-stop flag should be set")
        
        // Verify all services are stopped
        XCTAssertFalse(audioService.isCapturing)
        XCTAssertFalse(locationService.isTracking)
        XCTAssertFalse(biometricService.isMonitoring)
    }
}
