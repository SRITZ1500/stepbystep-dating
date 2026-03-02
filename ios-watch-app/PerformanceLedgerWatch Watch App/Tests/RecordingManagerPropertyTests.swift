//
//  RecordingManagerPropertyTests.swift
//  StepByStep Dating
//
//  Property-based tests for RecordingManager orchestration
//

import XCTest
import CoreLocation
@testable import PerformanceLedgerWatch_Watch_App

/// Property-based tests for RecordingManager validation and correctness
final class RecordingManagerPropertyTests: XCTestCase {
    
    // MARK: - Test Configuration
    
    /// Number of random test cases to generate for each property test
    private let propertyTestIterations = 50
    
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
    
    // MARK: - Property 1: Recording Atomicity
    // **Validates: Requirements 5.1, 5.2, 5.3, 12.6, 17.3**
    
    func testProperty1_RecordingAtomicity_AllOrNothing() async throws {
        // Property: For any recording session, either all three data types (audio, location, biometric)
        // are captured successfully, or the entire recording is discarded with no partial data saved.
        
        // Request permissions once
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        for iteration in 0..<propertyTestIterations {
            // Generate random prompt
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            // Start recording
            try await recordingManager.startRecording(for: promptId)
            
            // Verify all services started (atomicity - all or nothing)
            XCTAssertTrue(recordingManager.isRecording,
                "Iteration \(iteration): Recording state must be true when all services start")
            XCTAssertTrue(audioService.isCapturing,
                "Iteration \(iteration): Audio service must be capturing")
            XCTAssertTrue(locationService.isTracking,
                "Iteration \(iteration): Location service must be tracking")
            XCTAssertTrue(biometricService.isMonitoring,
                "Iteration \(iteration): Biometric service must be monitoring")
            
            // Wait random duration (3-5 seconds for valid recording)
            let duration = Double.random(in: 3.0...5.0)
            try await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            
            // Stop recording and verify atomicity
            do {
                let heartbeat = try await recordingManager.stopRecording()
                
                // SUCCESS CASE: All services stopped atomically
                XCTAssertFalse(recordingManager.isRecording,
                    "Iteration \(iteration): Recording state must be false after successful stop")
                XCTAssertFalse(audioService.isCapturing,
                    "Iteration \(iteration): Audio service must be stopped")
                XCTAssertFalse(locationService.isTracking,
                    "Iteration \(iteration): Location service must be stopped")
                XCTAssertFalse(biometricService.isMonitoring,
                    "Iteration \(iteration): Biometric service must be stopped")
                
                // Verify all three data types are present (atomicity - complete data)
                XCTAssertNotNil(heartbeat.audioFileURL,
                    "Iteration \(iteration): Audio data must be present")
                XCTAssertNotNil(heartbeat.locationSnapshot,
                    "Iteration \(iteration): Location data must be present")
                XCTAssertNotNil(heartbeat.biometricSnapshot,
                    "Iteration \(iteration): Biometric data must be present")
                
                // Verify audio file exists
                XCTAssertTrue(FileManager.default.fileExists(atPath: heartbeat.audioFileURL.path),
                    "Iteration \(iteration): Audio file must exist when recording succeeds")
                
                // Clean up test file
                try? FileManager.default.removeItem(at: heartbeat.audioFileURL)
                
            } catch {
                // FAILURE CASE: All services must be stopped and no partial data saved
                XCTAssertFalse(recordingManager.isRecording,
                    "Iteration \(iteration): Recording state must be false after failure")
                XCTAssertFalse(audioService.isCapturing,
                    "Iteration \(iteration): Audio service must be stopped on failure")
                XCTAssertFalse(locationService.isTracking,
                    "Iteration \(iteration): Location service must be stopped on failure")
                XCTAssertFalse(biometricService.isMonitoring,
                    "Iteration \(iteration): Biometric service must be stopped on failure")
            }
            
            // Small delay between iterations
            try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
        }
    }
    
    func testProperty1_RecordingAtomicity_FailureDiscardsAll() async throws {
        // Property: If any service fails during recording, all services are cancelled and partial data is discarded
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        for iteration in 0..<min(propertyTestIterations, 20) {
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            // Start recording
            try await recordingManager.startRecording(for: promptId)
            
            // Simulate failure by stopping too early (< 3 seconds)
            let shortDuration = Double.random(in: 0.1...2.9)
            try await Task.sleep(nanoseconds: UInt64(shortDuration * 1_000_000_000))
            
            // Attempt to stop (should fail due to duration)
            do {
                _ = try await recordingManager.stopRecording()
                XCTFail("Iteration \(iteration): Expected recordingTooShort error")
            } catch RecordingError.recordingTooShort {
                // Expected failure - verify atomicity: all services stopped, no partial data
                XCTAssertFalse(recordingManager.isRecording,
                    "Iteration \(iteration): Recording must be stopped after failure")
                XCTAssertFalse(audioService.isCapturing,
                    "Iteration \(iteration): Audio service must be stopped after failure")
                XCTAssertFalse(locationService.isTracking,
                    "Iteration \(iteration): Location service must be stopped after failure")
                XCTAssertFalse(biometricService.isMonitoring,
                    "Iteration \(iteration): Biometric service must be stopped after failure")
                
                // Verify recording state is reset
                XCTAssertEqual(recordingManager.recordingDuration, 0.0,
                    "Iteration \(iteration): Duration must be reset after failure")
            } catch {
                XCTFail("Iteration \(iteration): Unexpected error: \(error)")
            }
            
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    
    // MARK: - Property 2: Data Consistency
    // **Validates: Requirement 5.4**
    
    func testProperty2_DataConsistency_DurationMatch() async throws {
        // Property: For any TelemetryHeartbeat, the audio duration must match the biometric
        // recording duration within a tolerance of 1 second.
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        for iteration in 0..<propertyTestIterations {
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            // Start recording
            try await recordingManager.startRecording(for: promptId)
            
            // Wait random valid duration (3-10 seconds)
            let duration = Double.random(in: 3.0...10.0)
            try await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            
            // Stop recording
            do {
                let heartbeat = try await recordingManager.stopRecording()
                
                // Verify audio duration matches biometric duration within 1 second tolerance
                let audioDuration = heartbeat.audioDuration
                let biometricDuration = heartbeat.biometricSnapshot.recordingDuration
                let durationDifference = abs(audioDuration - biometricDuration)
                
                XCTAssertLessThanOrEqual(durationDifference, 1.0,
                    "Iteration \(iteration): Audio duration (\(audioDuration)s) must match biometric duration (\(biometricDuration)s) within 1 second. Difference: \(durationDifference)s")
                
                // Verify both durations are reasonable (close to expected duration)
                XCTAssertGreaterThan(audioDuration, duration - 1.0,
                    "Iteration \(iteration): Audio duration should be close to expected duration")
                XCTAssertLessThan(audioDuration, duration + 1.0,
                    "Iteration \(iteration): Audio duration should be close to expected duration")
                
                // Clean up
                try? FileManager.default.removeItem(at: heartbeat.audioFileURL)
                
            } catch {
                XCTFail("Iteration \(iteration): Unexpected error during recording: \(error)")
            }
            
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    
    func testProperty2_DataConsistency_DurationValidation() async throws {
        // Property: Recording manager enforces duration consistency and rejects mismatched durations
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        // Test various durations to ensure consistency is maintained
        let testDurations: [TimeInterval] = [3.0, 5.0, 7.5, 10.0]
        
        for (index, duration) in testDurations.enumerated() {
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            try await recordingManager.startRecording(for: promptId)
            try await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            
            let heartbeat = try await recordingManager.stopRecording()
            
            // Verify consistency property holds
            let durationDiff = abs(heartbeat.audioDuration - heartbeat.biometricSnapshot.recordingDuration)
            XCTAssertLessThanOrEqual(durationDiff, 1.0,
                "Test \(index): Duration consistency must be maintained for \(duration)s recording")
            
            try? FileManager.default.removeItem(at: heartbeat.audioFileURL)
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    
    // MARK: - Property 6: Recording State Exclusivity
    // **Validates: Requirement 5.5**
    
    func testProperty6_RecordingStateExclusivity_NoConcurrentRecordings() async throws {
        // Property: For any time t, isRecording is true for at most one recording session at time t
        // (concurrent recordings are prevented).
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        for iteration in 0..<min(propertyTestIterations, 30) {
            let promptId1 = AppConfiguration.prompts[0].id
            let promptId2 = AppConfiguration.prompts[1].id
            
            // Start first recording
            try await recordingManager.startRecording(for: promptId1)
            XCTAssertTrue(recordingManager.isRecording,
                "Iteration \(iteration): First recording should be active")
            
            // Attempt to start second recording while first is active
            do {
                try await recordingManager.startRecording(for: promptId2)
                XCTFail("Iteration \(iteration): Should not allow concurrent recordings")
            } catch RecordingError.alreadyRecording {
                // Expected - verify exclusivity maintained
                XCTAssertTrue(recordingManager.isRecording,
                    "Iteration \(iteration): First recording should still be active")
                XCTAssertTrue(audioService.isCapturing,
                    "Iteration \(iteration): Audio service should still be capturing")
                XCTAssertTrue(locationService.isTracking,
                    "Iteration \(iteration): Location service should still be tracking")
                XCTAssertTrue(biometricService.isMonitoring,
                    "Iteration \(iteration): Biometric service should still be monitoring")
            } catch {
                XCTFail("Iteration \(iteration): Unexpected error: \(error)")
            }
            
            // Clean up first recording
            recordingManager.cancelRecording()
            try await Task.sleep(nanoseconds: 200_000_000) // Wait for cleanup
            
            XCTAssertFalse(recordingManager.isRecording,
                "Iteration \(iteration): Recording should be stopped after cancel")
            
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    
    func testProperty6_RecordingStateExclusivity_SequentialRecordings() async throws {
        // Property: Sequential recordings are allowed (exclusivity only prevents concurrent)
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        // Test multiple sequential recordings
        for iteration in 0..<min(propertyTestIterations, 20) {
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            // Start recording
            try await recordingManager.startRecording(for: promptId)
            XCTAssertTrue(recordingManager.isRecording,
                "Iteration \(iteration): Recording should be active")
            
            // Wait minimum duration
            try await Task.sleep(nanoseconds: 3_100_000_000) // 3.1 seconds
            
            // Stop recording
            let heartbeat = try await recordingManager.stopRecording()
            XCTAssertFalse(recordingManager.isRecording,
                "Iteration \(iteration): Recording should be stopped")
            
            // Verify we can immediately start another recording (no exclusivity violation)
            let nextPromptId = AppConfiguration.prompts.randomElement()!.id
            try await recordingManager.startRecording(for: nextPromptId)
            XCTAssertTrue(recordingManager.isRecording,
                "Iteration \(iteration): Next recording should be allowed")
            
            // Clean up
            recordingManager.cancelRecording()
            try await Task.sleep(nanoseconds: 200_000_000)
            
            try? FileManager.default.removeItem(at: heartbeat.audioFileURL)
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    
    // MARK: - Property 9: Service Coordination
    // **Validates: Requirements 5.1, 5.2, 14.1, 17.1, 17.2**
    
    func testProperty9_ServiceCoordination_ConcurrentStart() async throws {
        // Property: When recording starts, all three services (Audio, Location, Biometric)
        // start concurrently.
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        for iteration in 0..<propertyTestIterations {
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            // Record time before starting
            let startTime = Date()
            
            // Start recording (should start all services concurrently)
            try await recordingManager.startRecording(for: promptId)
            
            // Record time after starting
            let endTime = Date()
            let startupDuration = endTime.timeIntervalSince(startTime)
            
            // Verify all services are active immediately after start
            XCTAssertTrue(recordingManager.isRecording,
                "Iteration \(iteration): Recording should be active")
            XCTAssertTrue(audioService.isCapturing,
                "Iteration \(iteration): Audio service should be capturing")
            XCTAssertTrue(locationService.isTracking,
                "Iteration \(iteration): Location service should be tracking")
            XCTAssertTrue(biometricService.isMonitoring,
                "Iteration \(iteration): Biometric service should be monitoring")
            
            // Verify concurrent startup (should be fast, not sequential)
            // Concurrent startup should take < 2 seconds, sequential would take much longer
            XCTAssertLessThan(startupDuration, 2.0,
                "Iteration \(iteration): Concurrent startup should be fast (< 2s), was \(startupDuration)s")
            
            // Clean up
            recordingManager.cancelRecording()
            try await Task.sleep(nanoseconds: 200_000_000)
        }
    }
    
    func testProperty9_ServiceCoordination_ConcurrentStop() async throws {
        // Property: When recording stops, all three services stop concurrently.
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        for iteration in 0..<propertyTestIterations {
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            // Start recording
            try await recordingManager.startRecording(for: promptId)
            
            // Wait minimum duration
            try await Task.sleep(nanoseconds: 3_100_000_000) // 3.1 seconds
            
            // Record time before stopping
            let stopStartTime = Date()
            
            // Stop recording (should stop all services concurrently)
            let heartbeat = try await recordingManager.stopRecording()
            
            // Record time after stopping
            let stopEndTime = Date()
            let stopDuration = stopEndTime.timeIntervalSince(stopStartTime)
            
            // Verify all services are stopped immediately after stop
            XCTAssertFalse(recordingManager.isRecording,
                "Iteration \(iteration): Recording should be stopped")
            XCTAssertFalse(audioService.isCapturing,
                "Iteration \(iteration): Audio service should be stopped")
            XCTAssertFalse(locationService.isTracking,
                "Iteration \(iteration): Location service should be stopped")
            XCTAssertFalse(biometricService.isMonitoring,
                "Iteration \(iteration): Biometric service should be stopped")
            
            // Verify concurrent stop (should be fast, not sequential)
            XCTAssertLessThan(stopDuration, 2.0,
                "Iteration \(iteration): Concurrent stop should be fast (< 2s), was \(stopDuration)s")
            
            // Clean up
            try? FileManager.default.removeItem(at: heartbeat.audioFileURL)
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    
    func testProperty9_ServiceCoordination_AtomicStateTransitions() async throws {
        // Property: Service state transitions are atomic - all services transition together
        
        let audioPermission = await audioService.requestMicrophonePermission()
        let locationPermission = await locationService.requestLocationPermission()
        let healthPermission = await biometricService.requestHealthKitPermission()
        
        guard audioPermission && locationPermission && healthPermission else {
            throw XCTSkip("Required permissions not granted - skipping property test")
        }
        
        for iteration in 0..<min(propertyTestIterations, 30) {
            let promptId = AppConfiguration.prompts.randomElement()!.id
            
            // Before start: all services should be inactive
            XCTAssertFalse(audioService.isCapturing,
                "Iteration \(iteration): Audio should be inactive before start")
            XCTAssertFalse(locationService.isTracking,
                "Iteration \(iteration): Location should be inactive before start")
            XCTAssertFalse(biometricService.isMonitoring,
                "Iteration \(iteration): Biometric should be inactive before start")
            
            // Start recording
            try await recordingManager.startRecording(for: promptId)
            
            // After start: all services should be active (atomic transition)
            let allActive = audioService.isCapturing && 
                           locationService.isTracking && 
                           biometricService.isMonitoring
            XCTAssertTrue(allActive,
                "Iteration \(iteration): All services must be active after start (atomic transition)")
            
            // Wait minimum duration
            try await Task.sleep(nanoseconds: 3_100_000_000)
            
            // Stop recording
            let heartbeat = try await recordingManager.stopRecording()
            
            // After stop: all services should be inactive (atomic transition)
            let allInactive = !audioService.isCapturing && 
                             !locationService.isTracking && 
                             !biometricService.isMonitoring
            XCTAssertTrue(allInactive,
                "Iteration \(iteration): All services must be inactive after stop (atomic transition)")
            
            // Clean up
            try? FileManager.default.removeItem(at: heartbeat.audioFileURL)
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
}
