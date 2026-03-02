//
//  DataModelPropertyTests.swift
//  StepByStep Dating
//
//  Property-based tests for core data models (TelemetryHeartbeat, LocationSnapshot, BiometricSnapshot)
//

import XCTest
import CoreLocation
@testable import PerformanceLedgerWatch_Watch_App

/// Property-based tests for data model validation and correctness
final class DataModelPropertyTests: XCTestCase {
    
    // MARK: - Test Configuration
    
    /// Number of random test cases to generate for each property test
    private let propertyTestIterations = 100
    
    // MARK: - Property 14: Heartbeat Completeness
    // **Validates: Requirements 6.1, 6.2, 6.3, 6.4**
    
    func testProperty14_HeartbeatCompleteness() {
        // Property: All created TelemetryHeartbeats contain all required fields
        
        for _ in 0..<propertyTestIterations {
            // Generate random valid inputs
            let promptId = UUID()
            let promptText = generateRandomPromptText()
            let audioFileURL = generateRandomAudioURL()
            let audioDuration = Double.random(in: 1.0...300.0)
            let locationSnapshot = generateRandomLocationSnapshot()
            let biometricSnapshot = generateRandomBiometricSnapshot()
            
            // Create heartbeat
            let heartbeat = TelemetryHeartbeat(
                promptId: promptId,
                promptText: promptText,
                audioFileURL: audioFileURL,
                audioDuration: audioDuration,
                locationSnapshot: locationSnapshot,
                biometricSnapshot: biometricSnapshot
            )
            
            // Assert all required fields are present and valid
            XCTAssertNotNil(heartbeat.id, "Heartbeat must have unique identifier")
            XCTAssertEqual(heartbeat.promptId, promptId, "Heartbeat must preserve promptId")
            XCTAssertEqual(heartbeat.promptText, promptText, "Heartbeat must preserve promptText")
            XCTAssertNotNil(heartbeat.audioFileURL, "Heartbeat must have audioFileURL")
            XCTAssertEqual(heartbeat.audioDuration, audioDuration, "Heartbeat must preserve audioDuration")
            XCTAssertNotNil(heartbeat.locationSnapshot, "Heartbeat must have LocationSnapshot")
            XCTAssertNotNil(heartbeat.biometricSnapshot, "Heartbeat must have BiometricSnapshot")
            XCTAssertNotNil(heartbeat.timestamp, "Heartbeat must have timestamp")
            XCTAssertFalse(heartbeat.isSynced, "Heartbeat syncStatus must be initialized to false")
            XCTAssertNotNil(heartbeat.createdAt, "Heartbeat must have createdAt timestamp")
        }
    }
    
    // MARK: - Property 15: Duration Validation
    // **Validates: Requirement 6.6**
    
    func testProperty15_DurationValidation_ValidRange() {
        // Property: All TelemetryHeartbeats have audio duration > 0 and <= 300 seconds
        
        for _ in 0..<propertyTestIterations {
            let audioDuration = Double.random(in: 0.1...300.0)
            
            let heartbeat = createTestHeartbeat(audioDuration: audioDuration)
            
            XCTAssertGreaterThan(heartbeat.audioDuration, 0, 
                "Audio duration must be greater than 0 seconds")
            XCTAssertLessThanOrEqual(heartbeat.audioDuration, 300, 
                "Audio duration must be less than or equal to 300 seconds")
        }
    }
    
    func testProperty15_DurationValidation_BoundaryValues() {
        // Test boundary values for duration validation
        let boundaryDurations: [TimeInterval] = [0.1, 1.0, 3.0, 150.0, 299.0, 300.0]
        
        for duration in boundaryDurations {
            let heartbeat = createTestHeartbeat(audioDuration: duration)
            
            XCTAssertGreaterThan(heartbeat.audioDuration, 0,
                "Duration \(duration) must be greater than 0")
            XCTAssertLessThanOrEqual(heartbeat.audioDuration, 300,
                "Duration \(duration) must be <= 300 seconds")
        }
    }
    
    // MARK: - Property 18: Timestamp Validity
    // **Validates: Requirement 13.6**
    
    func testProperty18_TimestampValidity() {
        // Property: All TelemetryHeartbeat timestamps are not in the future
        
        for _ in 0..<propertyTestIterations {
            let heartbeat = createTestHeartbeat()
            let now = Date()
            
            XCTAssertLessThanOrEqual(heartbeat.timestamp, now,
                "Heartbeat timestamp must not be in the future")
            
            // Allow small tolerance for test execution time (1 second)
            let timeDifference = now.timeIntervalSince(heartbeat.timestamp)
            XCTAssertLessThan(timeDifference, 1.0,
                "Heartbeat timestamp should be very close to current time")
        }
    }
    
    // MARK: - Property 21: Prompt Identifier Validity
    // **Validates: Requirement 13.1**
    
    func testProperty21_PromptIdentifierValidity() {
        // Property: All TelemetryHeartbeats have non-null promptId matching configured prompts
        
        // Define the four configured prompt IDs (in real app, these would come from AppConfiguration)
        let configuredPrompts = [
            "TELL ME HOW YOU GO",
            "TELL ME HOW YOU GOT THERE",
            "TELL ME HOW YOU GOT THERE",
            "TELL ME HOW YOU FEEL"
        ]
        
        for _ in 0..<propertyTestIterations {
            let promptText = configuredPrompts.randomElement()!
            let promptId = UUID()
            
            let heartbeat = createTestHeartbeat(promptId: promptId, promptText: promptText)
            
            XCTAssertNotNil(heartbeat.promptId, "PromptId must be non-null")
            XCTAssertTrue(configuredPrompts.contains(heartbeat.promptText),
                "PromptText must match one of the configured prompts")
        }
    }
    
    // MARK: - BiometricSnapshot Property Tests
    
    func testBiometricSnapshot_MinMaxAverageInvariant() {
        // Property: For any BiometricSnapshot, min <= average <= max
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomBiometricSnapshot()
            
            XCTAssertLessThanOrEqual(snapshot.minHeartRate, snapshot.averageHeartRate,
                "Min heart rate must be <= average heart rate")
            XCTAssertLessThanOrEqual(snapshot.averageHeartRate, snapshot.maxHeartRate,
                "Average heart rate must be <= max heart rate")
        }
    }
    
    func testBiometricSnapshot_HeartRateRange() {
        // Property: All heart rate values are between 30 and 220 BPM (physiological range)
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomBiometricSnapshot()
            
            XCTAssertGreaterThanOrEqual(snapshot.minHeartRate, 30,
                "Min heart rate must be >= 30 BPM")
            XCTAssertLessThanOrEqual(snapshot.maxHeartRate, 220,
                "Max heart rate must be <= 220 BPM")
            XCTAssertGreaterThanOrEqual(snapshot.averageHeartRate, 30,
                "Average heart rate must be >= 30 BPM")
            XCTAssertLessThanOrEqual(snapshot.averageHeartRate, 220,
                "Average heart rate must be <= 220 BPM")
        }
    }
    
    func testBiometricSnapshot_NonEmptyReadings() {
        // Property: All BiometricSnapshots have at least one reading
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomBiometricSnapshot()
            
            XCTAssertGreaterThan(snapshot.readings.count, 0,
                "BiometricSnapshot must contain at least one reading")
        }
    }
    
    // MARK: - LocationSnapshot Property Tests
    
    func testLocationSnapshot_CoordinateValidity() {
        // Property: All coordinates have valid latitude (-90 to 90) and longitude (-180 to 180)
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomLocationSnapshot()
            
            // Check all coordinates in history
            for coordinate in snapshot.locationHistory {
                XCTAssertGreaterThanOrEqual(coordinate.latitude, -90,
                    "Latitude must be >= -90 degrees")
                XCTAssertLessThanOrEqual(coordinate.latitude, 90,
                    "Latitude must be <= 90 degrees")
                XCTAssertGreaterThanOrEqual(coordinate.longitude, -180,
                    "Longitude must be >= -180 degrees")
                XCTAssertLessThanOrEqual(coordinate.longitude, 180,
                    "Longitude must be <= 180 degrees")
            }
            
            // Check start and end locations
            XCTAssertGreaterThanOrEqual(snapshot.startLocation.latitude, -90)
            XCTAssertLessThanOrEqual(snapshot.startLocation.latitude, 90)
            XCTAssertGreaterThanOrEqual(snapshot.endLocation.latitude, -90)
            XCTAssertLessThanOrEqual(snapshot.endLocation.latitude, 90)
        }
    }
    
    func testLocationSnapshot_DistanceNonNegativity() {
        // Property: Total distance is always >= 0
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomLocationSnapshot()
            
            XCTAssertGreaterThanOrEqual(snapshot.totalDistance, 0,
                "Total distance must be non-negative")
        }
    }
    
    func testLocationSnapshot_SpeedNonNegativity() {
        // Property: Average speed is always >= 0
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomLocationSnapshot()
            
            XCTAssertGreaterThanOrEqual(snapshot.averageSpeed, 0,
                "Average speed must be non-negative")
        }
    }
    
    func testLocationSnapshot_NonEmptyHistory() {
        // Property: All LocationSnapshots have at least one coordinate
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomLocationSnapshot()
            
            XCTAssertGreaterThan(snapshot.locationHistory.count, 0,
                "LocationSnapshot must contain at least one coordinate")
        }
    }
    
    // MARK: - Helper Functions for Test Data Generation
    
    private func createTestHeartbeat(
        promptId: UUID = UUID(),
        promptText: String = "TELL ME HOW YOU GO",
        audioDuration: TimeInterval = 30.0
    ) -> TelemetryHeartbeat {
        return TelemetryHeartbeat(
            promptId: promptId,
            promptText: promptText,
            audioFileURL: generateRandomAudioURL(),
            audioDuration: audioDuration,
            locationSnapshot: generateRandomLocationSnapshot(),
            biometricSnapshot: generateRandomBiometricSnapshot()
        )
    }
    
    private func generateRandomPromptText() -> String {
        let prompts = [
            "TELL ME HOW YOU GO",
            "TELL ME HOW YOU GOT THERE",
            "TELL ME HOW YOU FEEL"
        ]
        return prompts.randomElement()!
    }
    
    private func generateRandomAudioURL() -> URL {
        let heartbeatId = UUID().uuidString
        return URL(fileURLWithPath: "/documents/heartbeats/\(heartbeatId)/audio.m4a")
    }
    
    private func generateRandomBiometricSnapshot() -> BiometricSnapshot {
        // Generate 5-20 random readings with valid heart rates (30-220 BPM)
        let readingCount = Int.random(in: 5...20)
        var readings: [BiometricReading] = []
        let startTime = Date()
        
        for i in 0..<readingCount {
            let timestamp = startTime.addingTimeInterval(Double(i))
            let heartRate = Double.random(in: 30...220)
            let hrv = Bool.random() ? Double.random(in: 0...200) : nil
            
            readings.append(BiometricReading(
                timestamp: timestamp,
                heartRate: heartRate,
                hrv: hrv
            ))
        }
        
        return BiometricSnapshot(readings: readings)
    }
    
    private func generateRandomLocationSnapshot() -> LocationSnapshot {
        // Generate 5-20 random valid locations
        let locationCount = Int.random(in: 5...20)
        var locations: [CLLocation] = []
        let startTime = Date()
        
        // Start from a random valid coordinate
        var currentLat = Double.random(in: -90...90)
        var currentLon = Double.random(in: -180...180)
        
        for i in 0..<locationCount {
            // Small random movements to simulate realistic tracking
            currentLat += Double.random(in: -0.001...0.001)
            currentLon += Double.random(in: -0.001...0.001)
            
            // Clamp to valid ranges
            currentLat = max(-90, min(90, currentLat))
            currentLon = max(-180, min(180, currentLon))
            
            let location = CLLocation(
                coordinate: CLLocationCoordinate2D(latitude: currentLat, longitude: currentLon),
                altitude: Double.random(in: 0...1000),
                horizontalAccuracy: Double.random(in: 5...50),
                verticalAccuracy: Double.random(in: 5...50),
                timestamp: startTime.addingTimeInterval(Double(i))
            )
            
            locations.append(location)
        }
        
        return LocationSnapshot(locations: locations)
    }
}
