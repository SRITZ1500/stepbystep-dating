//
//  NavigationControllerTests.swift
//  StepByStep Dating
//
//  Unit tests for NavigationController basic functionality
//

import XCTest
@testable import PerformanceLedgerWatch_Watch_App

final class NavigationControllerTests: XCTestCase {
    
    var navigationController: NavigationController!
    
    override func setUp() {
        super.setUp()
        navigationController = NavigationController()
    }
    
    override func tearDown() {
        navigationController = nil
        super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func testInitialization() {
        XCTAssertEqual(navigationController.currentScreenIndex, 0,
            "Should start at first screen")
        XCTAssertEqual(navigationController.screens.count, 4,
            "Should have 4 screens")
    }
    
    // MARK: - Navigation Tests
    
    func testNavigateToNext() {
        navigationController.navigateToNext()
        XCTAssertEqual(navigationController.currentScreenIndex, 1)
        
        navigationController.navigateToNext()
        XCTAssertEqual(navigationController.currentScreenIndex, 2)
        
        navigationController.navigateToNext()
        XCTAssertEqual(navigationController.currentScreenIndex, 3)
        
        // Should not go beyond last screen
        navigationController.navigateToNext()
        XCTAssertEqual(navigationController.currentScreenIndex, 3)
    }
    
    func testNavigateToPrevious() {
        // Navigate to screen 3
        navigationController.currentScreenIndex = 3
        
        navigationController.navigateToPrevious()
        XCTAssertEqual(navigationController.currentScreenIndex, 2)
        
        navigationController.navigateToPrevious()
        XCTAssertEqual(navigationController.currentScreenIndex, 1)
        
        navigationController.navigateToPrevious()
        XCTAssertEqual(navigationController.currentScreenIndex, 0)
        
        // Should not go before first screen
        navigationController.navigateToPrevious()
        XCTAssertEqual(navigationController.currentScreenIndex, 0)
    }
    
    func testNavigateToScreen() {
        navigationController.navigateToScreen(index: 2)
        XCTAssertEqual(navigationController.currentScreenIndex, 2)
        
        navigationController.navigateToScreen(index: 0)
        XCTAssertEqual(navigationController.currentScreenIndex, 0)
        
        navigationController.navigateToScreen(index: 3)
        XCTAssertEqual(navigationController.currentScreenIndex, 3)
    }
    
    func testNavigateToInvalidScreen() {
        let initialIndex = navigationController.currentScreenIndex
        
        // Try to navigate to negative index
        navigationController.navigateToScreen(index: -1)
        XCTAssertEqual(navigationController.currentScreenIndex, initialIndex,
            "Should not change index for negative value")
        
        // Try to navigate beyond last screen
        navigationController.navigateToScreen(index: 10)
        XCTAssertEqual(navigationController.currentScreenIndex, initialIndex,
            "Should not change index for out of bounds value")
    }
    
    func testResetToStart() {
        navigationController.currentScreenIndex = 3
        navigationController.resetToStart()
        XCTAssertEqual(navigationController.currentScreenIndex, 0)
    }
    
    // MARK: - Completion Tests
    
    func testMarkScreenCompleted() {
        let heartbeat = createTestHeartbeat(
            promptId: navigationController.screens[0].id,
            promptText: navigationController.screens[0].promptText
        )
        
        navigationController.markScreenCompleted(at: 0, with: heartbeat)
        
        XCTAssertTrue(navigationController.screens[0].isCompleted)
        XCTAssertNotNil(navigationController.screens[0].associatedHeartbeat)
        XCTAssertEqual(navigationController.screens[0].associatedHeartbeat?.id, heartbeat.id)
    }
    
    func testMarkScreenCompletedInvalidIndex() {
        let heartbeat = createTestHeartbeat(
            promptId: UUID(),
            promptText: "Test"
        )
        
        // Try invalid indices
        navigationController.markScreenCompleted(at: -1, with: heartbeat)
        navigationController.markScreenCompleted(at: 10, with: heartbeat)
        
        // Verify no screens were marked completed
        for screen in navigationController.screens {
            XCTAssertFalse(screen.isCompleted)
        }
    }
    
    func testCurrentScreen() {
        let currentScreen = navigationController.currentScreen
        XCTAssertNotNil(currentScreen)
        XCTAssertEqual(currentScreen?.promptNumber, 1)
        
        navigationController.navigateToNext()
        let nextScreen = navigationController.currentScreen
        XCTAssertNotNil(nextScreen)
        XCTAssertEqual(nextScreen?.promptNumber, 2)
    }
    
    // MARK: - Helper Methods
    
    private func createTestHeartbeat(promptId: UUID, promptText: String) -> TelemetryHeartbeat {
        let locations = [
            CLLocation(latitude: 37.7749, longitude: -122.4194)
        ]
        let locationSnapshot = LocationSnapshot(locations: locations)
        
        let readings = [
            BiometricReading(timestamp: Date(), heartRate: 75.0, hrv: 50.0)
        ]
        let biometricSnapshot = BiometricSnapshot(readings: readings)
        
        return TelemetryHeartbeat(
            promptId: promptId,
            promptText: promptText,
            audioFileURL: URL(fileURLWithPath: "/test/audio.m4a"),
            audioDuration: 30.0,
            locationSnapshot: locationSnapshot,
            biometricSnapshot: biometricSnapshot
        )
    }
}
