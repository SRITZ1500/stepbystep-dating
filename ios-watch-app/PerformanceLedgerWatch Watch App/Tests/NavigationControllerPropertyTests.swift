//
//  NavigationControllerPropertyTests.swift
//  StepByStep Dating
//
//  Property-based tests for NavigationController
//

import XCTest
import CoreLocation
@testable import PerformanceLedgerWatch_Watch_App

/// Property-based tests for NavigationController navigation and state preservation
final class NavigationControllerPropertyTests: XCTestCase {
    
    // MARK: - Test Configuration
    
    /// Number of random test cases to generate for each property test
    private let propertyTestIterations = 100
    
    // MARK: - Property 22: Navigation State Preservation
    // **Validates: Requirement 11.3**
    
    func testProperty22_NavigationStatePreservation_RecordingState() {
        // Property: For any navigation between screens, the recording state and saved heartbeats
        // of previous screens are preserved unchanged
        
        for _ in 0..<propertyTestIterations {
            let navigationController = NavigationController()
            
            // Create random heartbeats for some screens
            let numberOfCompletedScreens = Int.random(in: 0...4)
            var originalHeartbeats: [Int: TelemetryHeartbeat] = [:]
            
            for i in 0..<numberOfCompletedScreens {
                let heartbeat = generateRandomHeartbeat(
                    promptId: navigationController.screens[i].id,
                    promptText: navigationController.screens[i].promptText
                )
                navigationController.markScreenCompleted(at: i, with: heartbeat)
                originalHeartbeats[i] = heartbeat
            }
            
            // Capture initial state
            let initialCompletionStates = navigationController.screens.map { $0.isCompleted }
            let initialHeartbeats = navigationController.screens.map { $0.associatedHeartbeat }
            
            // Perform random navigation operations
            let navigationOperations = Int.random(in: 1...10)
            for _ in 0..<navigationOperations {
                let operation = Int.random(in: 0...2)
                switch operation {
                case 0:
                    navigationController.navigateToNext()
                case 1:
                    navigationController.navigateToPrevious()
                case 2:
                    let randomIndex = Int.random(in: 0..<navigationController.screens.count)
                    navigationController.navigateToScreen(index: randomIndex)
                default:
                    break
                }
            }
            
            // Verify state preservation after navigation
            let finalCompletionStates = navigationController.screens.map { $0.isCompleted }
            let finalHeartbeats = navigationController.screens.map { $0.associatedHeartbeat }
            
            XCTAssertEqual(initialCompletionStates, finalCompletionStates,
                "Completion states must be preserved across navigation")
            
            // Verify heartbeat data is preserved
            for (index, initialHeartbeat) in initialHeartbeats.enumerated() {
                let finalHeartbeat = finalHeartbeats[index]
                
                if let initial = initialHeartbeat, let final = finalHeartbeat {
                    XCTAssertEqual(initial.id, final.id,
                        "Heartbeat ID must be preserved at screen \(index)")
                    XCTAssertEqual(initial.promptId, final.promptId,
                        "Heartbeat promptId must be preserved at screen \(index)")
                    XCTAssertEqual(initial.audioDuration, final.audioDuration,
                        "Heartbeat audioDuration must be preserved at screen \(index)")
                } else if initialHeartbeat == nil && finalHeartbeat == nil {
                    // Both nil is valid
                    continue
                } else {
                    XCTFail("Heartbeat presence changed at screen \(index)")
                }
            }
        }
    }
    
    func testProperty22_NavigationStatePreservation_ForwardBackwardNavigation() {
        // Property: Navigating forward then backward preserves all screen states
        
        for _ in 0..<propertyTestIterations {
            let navigationController = NavigationController()
            
            // Complete some random screens
            let screensToComplete = Int.random(in: 1...4)
            for i in 0..<screensToComplete {
                let heartbeat = generateRandomHeartbeat(
                    promptId: navigationController.screens[i].id,
                    promptText: navigationController.screens[i].promptText
                )
                navigationController.markScreenCompleted(at: i, with: heartbeat)
            }
            
            // Capture state at screen 0
            let initialStates = navigationController.screens.map { ($0.isCompleted, $0.associatedHeartbeat?.id) }
            
            // Navigate forward to a random screen
            let targetScreen = Int.random(in: 1...3)
            for _ in 0..<targetScreen {
                navigationController.navigateToNext()
            }
            
            // Navigate back to screen 0
            for _ in 0..<targetScreen {
                navigationController.navigateToPrevious()
            }
            
            // Verify state is preserved
            let finalStates = navigationController.screens.map { ($0.isCompleted, $0.associatedHeartbeat?.id) }
            
            XCTAssertEqual(initialStates.count, finalStates.count,
                "Screen count must remain constant")
            
            for (index, (initialState, finalState)) in zip(initialStates, finalStates).enumerated() {
                XCTAssertEqual(initialState.0, finalState.0,
                    "Completion state must be preserved at screen \(index)")
                XCTAssertEqual(initialState.1, finalState.1,
                    "Heartbeat ID must be preserved at screen \(index)")
            }
        }
    }
    
    func testProperty22_NavigationStatePreservation_DirectNavigation() {
        // Property: Direct navigation to any screen preserves all screen states
        
        for _ in 0..<propertyTestIterations {
            let navigationController = NavigationController()
            
            // Complete all screens with random heartbeats
            for i in 0..<navigationController.screens.count {
                let heartbeat = generateRandomHeartbeat(
                    promptId: navigationController.screens[i].id,
                    promptText: navigationController.screens[i].promptText
                )
                navigationController.markScreenCompleted(at: i, with: heartbeat)
            }
            
            // Capture initial state
            let initialStates = navigationController.screens.map { 
                ($0.isCompleted, $0.associatedHeartbeat?.id, $0.associatedHeartbeat?.audioDuration) 
            }
            
            // Perform random direct navigation
            let randomNavigations = Int.random(in: 5...15)
            for _ in 0..<randomNavigations {
                let randomIndex = Int.random(in: 0..<navigationController.screens.count)
                navigationController.navigateToScreen(index: randomIndex)
            }
            
            // Verify all states are preserved
            let finalStates = navigationController.screens.map { 
                ($0.isCompleted, $0.associatedHeartbeat?.id, $0.associatedHeartbeat?.audioDuration) 
            }
            
            for (index, (initial, final)) in zip(initialStates, finalStates).enumerated() {
                XCTAssertEqual(initial.0, final.0,
                    "Completion state must be preserved at screen \(index)")
                XCTAssertEqual(initial.1, final.1,
                    "Heartbeat ID must be preserved at screen \(index)")
                XCTAssertEqual(initial.2, final.2,
                    "Heartbeat duration must be preserved at screen \(index)")
            }
        }
    }
    
    // MARK: - Property 23: Completion Status Persistence
    // **Validates: Requirement 19.5**
    
    func testProperty23_CompletionStatusPersistence_AfterReRecording() {
        // Property: For any prompt that is re-recorded, the completion status remains true
        // after the replacement recording is saved
        
        for _ in 0..<propertyTestIterations {
            let navigationController = NavigationController()
            
            // Pick a random screen to test
            let screenIndex = Int.random(in: 0..<navigationController.screens.count)
            
            // Complete the screen with initial recording
            let initialHeartbeat = generateRandomHeartbeat(
                promptId: navigationController.screens[screenIndex].id,
                promptText: navigationController.screens[screenIndex].promptText
            )
            navigationController.markScreenCompleted(at: screenIndex, with: initialHeartbeat)
            
            // Verify initial completion
            XCTAssertTrue(navigationController.screens[screenIndex].isCompleted,
                "Screen must be marked as completed after initial recording")
            XCTAssertNotNil(navigationController.screens[screenIndex].associatedHeartbeat,
                "Screen must have associated heartbeat after initial recording")
            
            // Re-record the same screen (replacement recording)
            let replacementHeartbeat = generateRandomHeartbeat(
                promptId: navigationController.screens[screenIndex].id,
                promptText: navigationController.screens[screenIndex].promptText
            )
            navigationController.markScreenCompleted(at: screenIndex, with: replacementHeartbeat)
            
            // Verify completion status persists
            XCTAssertTrue(navigationController.screens[screenIndex].isCompleted,
                "Screen must remain completed after re-recording")
            XCTAssertNotNil(navigationController.screens[screenIndex].associatedHeartbeat,
                "Screen must have associated heartbeat after re-recording")
            
            // Verify the heartbeat was replaced (not the same as initial)
            XCTAssertNotEqual(
                navigationController.screens[screenIndex].associatedHeartbeat?.id,
                initialHeartbeat.id,
                "Heartbeat should be replaced with new recording"
            )
            XCTAssertEqual(
                navigationController.screens[screenIndex].associatedHeartbeat?.id,
                replacementHeartbeat.id,
                "New heartbeat should be the replacement recording"
            )
        }
    }
    
    func testProperty23_CompletionStatusPersistence_MultipleReRecordings() {
        // Property: Completion status persists through multiple re-recordings
        
        for _ in 0..<propertyTestIterations {
            let navigationController = NavigationController()
            
            // Pick a random screen
            let screenIndex = Int.random(in: 0..<navigationController.screens.count)
            
            // Perform multiple re-recordings (1-5 times)
            let reRecordingCount = Int.random(in: 1...5)
            var lastHeartbeatId: UUID?
            
            for iteration in 0..<reRecordingCount {
                let heartbeat = generateRandomHeartbeat(
                    promptId: navigationController.screens[screenIndex].id,
                    promptText: navigationController.screens[screenIndex].promptText
                )
                navigationController.markScreenCompleted(at: screenIndex, with: heartbeat)
                
                // Verify completion status after each re-recording
                XCTAssertTrue(navigationController.screens[screenIndex].isCompleted,
                    "Screen must remain completed after re-recording iteration \(iteration + 1)")
                XCTAssertNotNil(navigationController.screens[screenIndex].associatedHeartbeat,
                    "Screen must have heartbeat after re-recording iteration \(iteration + 1)")
                
                // Verify heartbeat was updated
                let currentHeartbeatId = navigationController.screens[screenIndex].associatedHeartbeat?.id
                if let lastId = lastHeartbeatId {
                    XCTAssertNotEqual(currentHeartbeatId, lastId,
                        "Each re-recording should create a new heartbeat")
                }
                lastHeartbeatId = currentHeartbeatId
            }
            
            // Final verification
            XCTAssertTrue(navigationController.screens[screenIndex].isCompleted,
                "Screen must be completed after all re-recordings")
        }
    }
    
    func testProperty23_CompletionStatusPersistence_WithNavigation() {
        // Property: Completion status persists after re-recording even with navigation
        
        for _ in 0..<propertyTestIterations {
            let navigationController = NavigationController()
            
            // Complete a random screen
            let screenIndex = Int.random(in: 0..<navigationController.screens.count)
            let initialHeartbeat = generateRandomHeartbeat(
                promptId: navigationController.screens[screenIndex].id,
                promptText: navigationController.screens[screenIndex].promptText
            )
            navigationController.markScreenCompleted(at: screenIndex, with: initialHeartbeat)
            
            // Navigate away and back
            let navigationSteps = Int.random(in: 1...5)
            for _ in 0..<navigationSteps {
                if Bool.random() {
                    navigationController.navigateToNext()
                } else {
                    navigationController.navigateToPrevious()
                }
            }
            
            // Navigate to the completed screen
            navigationController.navigateToScreen(index: screenIndex)
            
            // Re-record
            let replacementHeartbeat = generateRandomHeartbeat(
                promptId: navigationController.screens[screenIndex].id,
                promptText: navigationController.screens[screenIndex].promptText
            )
            navigationController.markScreenCompleted(at: screenIndex, with: replacementHeartbeat)
            
            // Verify completion persists
            XCTAssertTrue(navigationController.screens[screenIndex].isCompleted,
                "Completion status must persist after navigation and re-recording")
            XCTAssertEqual(
                navigationController.screens[screenIndex].associatedHeartbeat?.id,
                replacementHeartbeat.id,
                "Heartbeat must be updated to replacement recording"
            )
        }
    }
    
    func testProperty23_CompletionStatusPersistence_AllScreens() {
        // Property: All screens maintain completion status after re-recording
        
        for _ in 0..<propertyTestIterations {
            let navigationController = NavigationController()
            
            // Complete all screens
            for i in 0..<navigationController.screens.count {
                let heartbeat = generateRandomHeartbeat(
                    promptId: navigationController.screens[i].id,
                    promptText: navigationController.screens[i].promptText
                )
                navigationController.markScreenCompleted(at: i, with: heartbeat)
            }
            
            // Verify all are completed
            for i in 0..<navigationController.screens.count {
                XCTAssertTrue(navigationController.screens[i].isCompleted,
                    "Screen \(i) must be completed")
            }
            
            // Re-record a random subset of screens
            let screensToReRecord = Int.random(in: 1...4)
            var reRecordedIndices = Set<Int>()
            
            for _ in 0..<screensToReRecord {
                let randomIndex = Int.random(in: 0..<navigationController.screens.count)
                reRecordedIndices.insert(randomIndex)
                
                let newHeartbeat = generateRandomHeartbeat(
                    promptId: navigationController.screens[randomIndex].id,
                    promptText: navigationController.screens[randomIndex].promptText
                )
                navigationController.markScreenCompleted(at: randomIndex, with: newHeartbeat)
            }
            
            // Verify all screens still completed
            for i in 0..<navigationController.screens.count {
                XCTAssertTrue(navigationController.screens[i].isCompleted,
                    "Screen \(i) must remain completed after re-recordings")
                XCTAssertNotNil(navigationController.screens[i].associatedHeartbeat,
                    "Screen \(i) must have heartbeat after re-recordings")
            }
        }
    }
    
    // MARK: - Helper Functions for Test Data Generation
    
    private func generateRandomHeartbeat(
        promptId: UUID,
        promptText: String
    ) -> TelemetryHeartbeat {
        return TelemetryHeartbeat(
            promptId: promptId,
            promptText: promptText,
            audioFileURL: generateRandomAudioURL(),
            audioDuration: Double.random(in: 3.0...300.0),
            locationSnapshot: generateRandomLocationSnapshot(),
            biometricSnapshot: generateRandomBiometricSnapshot()
        )
    }
    
    private func generateRandomAudioURL() -> URL {
        let heartbeatId = UUID().uuidString
        return URL(fileURLWithPath: "/documents/heartbeats/\(heartbeatId)/audio.m4a")
    }
    
    private func generateRandomBiometricSnapshot() -> BiometricSnapshot {
        let readingCount = Int.random(in: 5...20)
        var readings: [BiometricReading] = []
        let startTime = Date()
        
        for i in 0..<readingCount {
            let timestamp = startTime.addingTimeInterval(Double(i))
            let heartRate = Double.random(in: 60...180)
            let hrv = Bool.random() ? Double.random(in: 20...100) : nil
            
            readings.append(BiometricReading(
                timestamp: timestamp,
                heartRate: heartRate,
                hrv: hrv
            ))
        }
        
        return BiometricSnapshot(readings: readings)
    }
    
    private func generateRandomLocationSnapshot() -> LocationSnapshot {
        let locationCount = Int.random(in: 5...20)
        var locations: [CLLocation] = []
        let startTime = Date()
        
        var currentLat = Double.random(in: -90...90)
        var currentLon = Double.random(in: -180...180)
        
        for i in 0..<locationCount {
            currentLat += Double.random(in: -0.001...0.001)
            currentLon += Double.random(in: -0.001...0.001)
            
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
