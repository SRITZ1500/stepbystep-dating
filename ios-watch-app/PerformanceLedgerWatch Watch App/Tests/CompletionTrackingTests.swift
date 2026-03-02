//
//  CompletionTrackingTests.swift
//  StepByStep Dating Tests
//
//  Tests for completion tracking and profile view functionality
//

import XCTest
@testable import PerformanceLedgerWatch_Watch_App

/// Tests for completion tracking functionality
/// Requirements 1.6, 19.1, 19.2, 19.3, 19.4, 19.5
final class CompletionTrackingTests: XCTestCase {
    
    var navigationController: NavigationController!
    var storageManager: StorageManager!
    var testHeartbeats: [TelemetryHeartbeat]!
    
    override func setUp() async throws {
        try await super.setUp()
        
        // Initialize navigation controller
        navigationController = NavigationController()
        
        // Initialize storage manager with test directory
        storageManager = StorageManager()
        
        // Create test heartbeats for each prompt
        testHeartbeats = navigationController.screens.map { screen in
            createTestHeartbeat(promptId: screen.id, promptText: screen.promptText)
        }
    }
    
    override func tearDown() async throws {
        // Clean up test data
        for heartbeat in testHeartbeats {
            try? await storageManager.delete(heartbeat.id)
        }
        
        navigationController = nil
        storageManager = nil
        testHeartbeats = nil
        
        try await super.tearDown()
    }
    
    // MARK: - Requirement 19.1: Track which prompts have been completed
    
    func testMarkScreenCompleted() {
        // Given: A screen that is not completed
        let screenIndex = 0
        XCTAssertFalse(navigationController.screens[screenIndex].isCompleted)
        
        // When: We mark it as completed with a heartbeat
        let heartbeat = testHeartbeats[screenIndex]
        navigationController.markScreenCompleted(at: screenIndex, with: heartbeat)
        
        // Then: The screen should be marked as completed
        XCTAssertTrue(navigationController.screens[screenIndex].isCompleted)
        XCTAssertEqual(navigationController.screens[screenIndex].associatedHeartbeat?.id, heartbeat.id)
    }
    
    func testMarkMultipleScreensCompleted() {
        // Given: Multiple screens that are not completed
        XCTAssertFalse(navigationController.screens[0].isCompleted)
        XCTAssertFalse(navigationController.screens[1].isCompleted)
        
        // When: We mark them as completed
        navigationController.markScreenCompleted(at: 0, with: testHeartbeats[0])
        navigationController.markScreenCompleted(at: 1, with: testHeartbeats[1])
        
        // Then: Both screens should be marked as completed
        XCTAssertTrue(navigationController.screens[0].isCompleted)
        XCTAssertTrue(navigationController.screens[1].isCompleted)
        XCTAssertFalse(navigationController.screens[2].isCompleted)
        XCTAssertFalse(navigationController.screens[3].isCompleted)
    }
    
    // MARK: - Requirement 19.2: Display completion status
    
    func testCompletionStatusDisplay() {
        // Given: A completed screen
        let screenIndex = 0
        navigationController.markScreenCompleted(at: screenIndex, with: testHeartbeats[screenIndex])
        
        // Then: The screen should show as completed
        XCTAssertTrue(navigationController.screens[screenIndex].isCompleted)
        XCTAssertNotNil(navigationController.screens[screenIndex].associatedHeartbeat)
    }
    
    // MARK: - Requirement 19.3: Calculate profile completion percentage
    
    func testProfileCompletionPercentage_NoCompletion() {
        // Given: No screens completed
        // When: We calculate completion percentage
        let percentage = navigationController.getProfileCompletionPercentage()
        
        // Then: Percentage should be 0%
        XCTAssertEqual(percentage, 0.0, accuracy: 0.01)
    }
    
    func testProfileCompletionPercentage_PartialCompletion() {
        // Given: 2 out of 4 screens completed
        navigationController.markScreenCompleted(at: 0, with: testHeartbeats[0])
        navigationController.markScreenCompleted(at: 1, with: testHeartbeats[1])
        
        // When: We calculate completion percentage
        let percentage = navigationController.getProfileCompletionPercentage()
        
        // Then: Percentage should be 50%
        XCTAssertEqual(percentage, 50.0, accuracy: 0.01)
    }
    
    func testProfileCompletionPercentage_FullCompletion() {
        // Given: All 4 screens completed
        for (index, heartbeat) in testHeartbeats.enumerated() {
            navigationController.markScreenCompleted(at: index, with: heartbeat)
        }
        
        // When: We calculate completion percentage
        let percentage = navigationController.getProfileCompletionPercentage()
        
        // Then: Percentage should be 100%
        XCTAssertEqual(percentage, 100.0, accuracy: 0.01)
    }
    
    func testIsProfileComplete_NotComplete() {
        // Given: Only 3 out of 4 screens completed
        for index in 0..<3 {
            navigationController.markScreenCompleted(at: index, with: testHeartbeats[index])
        }
        
        // When: We check if profile is complete
        let isComplete = navigationController.isProfileComplete()
        
        // Then: Profile should not be complete
        XCTAssertFalse(isComplete)
    }
    
    func testIsProfileComplete_Complete() {
        // Given: All 4 screens completed
        for (index, heartbeat) in testHeartbeats.enumerated() {
            navigationController.markScreenCompleted(at: index, with: heartbeat)
        }
        
        // When: We check if profile is complete
        let isComplete = navigationController.isProfileComplete()
        
        // Then: Profile should be complete
        XCTAssertTrue(isComplete)
    }
    
    // MARK: - Requirement 19.4: Allow re-recording of any prompt
    
    func testReRecordingReplacesHeartbeat() async throws {
        // Given: A screen with an existing recording
        let screenIndex = 0
        let originalHeartbeat = testHeartbeats[screenIndex]
        
        // Save original heartbeat
        try await storageManager.save(originalHeartbeat)
        navigationController.markScreenCompleted(at: screenIndex, with: originalHeartbeat)
        
        // When: We re-record the same prompt
        let newHeartbeat = createTestHeartbeat(
            promptId: originalHeartbeat.promptId,
            promptText: originalHeartbeat.promptText
        )
        try await storageManager.save(newHeartbeat)
        navigationController.markScreenCompleted(at: screenIndex, with: newHeartbeat)
        
        // Then: The new heartbeat should replace the old one
        let fetchedHeartbeat = try await storageManager.fetch(promptId: originalHeartbeat.promptId)
        XCTAssertNotNil(fetchedHeartbeat)
        XCTAssertEqual(fetchedHeartbeat?.id, newHeartbeat.id)
        XCTAssertNotEqual(fetchedHeartbeat?.id, originalHeartbeat.id)
        
        // And: The screen should still be marked as completed
        XCTAssertTrue(navigationController.screens[screenIndex].isCompleted)
    }
    
    // MARK: - Requirement 19.5: Maintain completion status when re-recording
    
    func testCompletionStatusMaintainedOnReRecording() async throws {
        // Given: A completed screen
        let screenIndex = 0
        let originalHeartbeat = testHeartbeats[screenIndex]
        
        try await storageManager.save(originalHeartbeat)
        navigationController.markScreenCompleted(at: screenIndex, with: originalHeartbeat)
        XCTAssertTrue(navigationController.screens[screenIndex].isCompleted)
        
        // When: We re-record the same prompt
        let newHeartbeat = createTestHeartbeat(
            promptId: originalHeartbeat.promptId,
            promptText: originalHeartbeat.promptText
        )
        try await storageManager.save(newHeartbeat)
        navigationController.markScreenCompleted(at: screenIndex, with: newHeartbeat)
        
        // Then: The completion status should be maintained
        XCTAssertTrue(navigationController.screens[screenIndex].isCompleted)
        XCTAssertEqual(navigationController.screens[screenIndex].associatedHeartbeat?.id, newHeartbeat.id)
    }
    
    func testProfileCompletionPercentageMaintainedOnReRecording() async throws {
        // Given: All 4 screens completed (100%)
        for (index, heartbeat) in testHeartbeats.enumerated() {
            try await storageManager.save(heartbeat)
            navigationController.markScreenCompleted(at: index, with: heartbeat)
        }
        
        XCTAssertEqual(navigationController.getProfileCompletionPercentage(), 100.0, accuracy: 0.01)
        
        // When: We re-record one prompt
        let screenIndex = 0
        let newHeartbeat = createTestHeartbeat(
            promptId: testHeartbeats[screenIndex].promptId,
            promptText: testHeartbeats[screenIndex].promptText
        )
        try await storageManager.save(newHeartbeat)
        navigationController.markScreenCompleted(at: screenIndex, with: newHeartbeat)
        
        // Then: Profile completion should still be 100%
        XCTAssertEqual(navigationController.getProfileCompletionPercentage(), 100.0, accuracy: 0.01)
        XCTAssertTrue(navigationController.isProfileComplete())
    }
    
    // MARK: - Integration Tests
    
    func testLoadCompletionStatusFromStorage() async throws {
        // Given: Heartbeats saved in storage
        for heartbeat in testHeartbeats {
            try await storageManager.save(heartbeat)
        }
        
        // When: We create a new navigation controller and load completion status
        let newNavigationController = NavigationController()
        let savedHeartbeats = try await storageManager.fetchAll()
        
        for (index, screen) in newNavigationController.screens.enumerated() {
            if let heartbeat = savedHeartbeats.first(where: { $0.promptId == screen.id }) {
                newNavigationController.markScreenCompleted(at: index, with: heartbeat)
            }
        }
        
        // Then: All screens should be marked as completed
        XCTAssertTrue(newNavigationController.isProfileComplete())
        XCTAssertEqual(newNavigationController.getProfileCompletionPercentage(), 100.0, accuracy: 0.01)
    }
    
    // MARK: - Helper Methods
    
    private func createTestHeartbeat(promptId: UUID, promptText: String) -> TelemetryHeartbeat {
        let locationSnapshot = LocationSnapshot(
            startLocation: LocationSnapshot.Coordinate(
                latitude: 37.7749,
                longitude: -122.4194,
                altitude: 0,
                timestamp: Date(),
                horizontalAccuracy: 10
            ),
            endLocation: LocationSnapshot.Coordinate(
                latitude: 37.7749,
                longitude: -122.4194,
                altitude: 0,
                timestamp: Date(),
                horizontalAccuracy: 10
            ),
            locationHistory: [],
            totalDistance: 0,
            averageSpeed: 0
        )
        
        let biometricSnapshot = BiometricSnapshot(
            averageHeartRate: 75,
            minHeartRate: 70,
            maxHeartRate: 80,
            heartRateVariability: nil,
            readings: [],
            recordingDuration: 30.0
        )
        
        // Create a temporary audio file for testing
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("m4a")
        
        // Create an empty file
        FileManager.default.createFile(atPath: tempURL.path, contents: Data())
        
        return TelemetryHeartbeat(
            promptId: promptId,
            promptText: promptText,
            audioFileURL: tempURL,
            audioDuration: 30.0,
            locationSnapshot: locationSnapshot,
            biometricSnapshot: biometricSnapshot
        )
    }
}
