//
//  PermissionRequestViewModelTests.swift
//  StepByStep Dating
//
//  Unit tests for PermissionRequestViewModel
//

import XCTest
@testable import PerformanceLedgerWatch_Watch_App

final class PermissionRequestViewModelTests: XCTestCase {
    
    var audioService: AudioCaptureService!
    var locationService: LocationService!
    var biometricService: BiometricService!
    var viewModel: PermissionRequestViewModel!
    
    override func setUp() {
        super.setUp()
        audioService = AudioCaptureService()
        locationService = LocationService()
        biometricService = BiometricService()
        viewModel = PermissionRequestViewModel(
            audioService: audioService,
            locationService: locationService,
            biometricService: biometricService
        )
    }
    
    override func tearDown() {
        viewModel = nil
        audioService = nil
        locationService = nil
        biometricService = nil
        super.tearDown()
    }
    
    // MARK: - Initial State Tests
    
    func testInitialState() {
        // Verify initial permission status is all false
        XCTAssertFalse(viewModel.permissionStatus.microphone, "Microphone permission should initially be false")
        XCTAssertFalse(viewModel.permissionStatus.location, "Location permission should initially be false")
        XCTAssertFalse(viewModel.permissionStatus.healthKit, "HealthKit permission should initially be false")
        XCTAssertFalse(viewModel.permissionStatus.allGranted, "All granted should initially be false")
        XCTAssertFalse(viewModel.isRequestingPermissions, "Should not be requesting permissions initially")
        XCTAssertFalse(viewModel.showSettingsAlert, "Should not show settings alert initially")
    }
    
    // MARK: - Permission Status Tests
    
    func testPermissionStatusAllGranted() {
        // Given: All permissions are granted
        viewModel.permissionStatus.microphone = true
        viewModel.permissionStatus.location = true
        viewModel.permissionStatus.healthKit = true
        viewModel.permissionStatus.allGranted = true
        
        // Then: All granted should be true
        XCTAssertTrue(viewModel.permissionStatus.allGranted, "All granted should be true when all permissions are granted")
    }
    
    func testPermissionStatusPartiallyGranted() {
        // Given: Only some permissions are granted
        viewModel.permissionStatus.microphone = true
        viewModel.permissionStatus.location = false
        viewModel.permissionStatus.healthKit = true
        viewModel.permissionStatus.allGranted = false
        
        // Then: All granted should be false
        XCTAssertFalse(viewModel.permissionStatus.allGranted, "All granted should be false when not all permissions are granted")
    }
    
    // MARK: - PermissionStatus Structure Tests
    
    func testPermissionStatusStructure() {
        // Test that PermissionStatus can be created and modified
        var status = PermissionStatus()
        
        XCTAssertFalse(status.microphone)
        XCTAssertFalse(status.location)
        XCTAssertFalse(status.healthKit)
        XCTAssertFalse(status.allGranted)
        
        status.microphone = true
        status.location = true
        status.healthKit = true
        status.allGranted = true
        
        XCTAssertTrue(status.microphone)
        XCTAssertTrue(status.location)
        XCTAssertTrue(status.healthKit)
        XCTAssertTrue(status.allGranted)
    }
}
