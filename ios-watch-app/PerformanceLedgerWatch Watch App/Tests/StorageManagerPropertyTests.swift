//
//  StorageManagerPropertyTests.swift
//  StepByStep Dating
//
//  Property-based tests for StorageManager
//

import XCTest
import CoreLocation
@testable import PerformanceLedgerWatch_Watch_App

/// Property-based tests for StorageManager validation and correctness
final class StorageManagerPropertyTests: XCTestCase {
    
    // MARK: - Test Configuration
    
    /// Number of random test cases to generate for each property test
    private let propertyTestIterations = 100
    
    var storageManager: StorageManager!
    var testDirectory: URL!
    var fileManager: FileManager!
    
    override func setUp() {
        super.setUp()
        fileManager = FileManager.default
        
        // Create a temporary test directory
        testDirectory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? fileManager.createDirectory(at: testDirectory, withIntermediateDirectories: true)
        
        // Create storage manager with test directory
        storageManager = StorageManager(fileManager: fileManager)
    }
    
    override func tearDown() {
        // Clean up test directory
        try? fileManager.removeItem(at: testDirectory)
        super.tearDown()
    }
    
    // MARK: - Helper Methods
    
    private func createTestAudioFile() -> URL {
        let audioURL = testDirectory.appendingPathComponent("test_audio_\(UUID().uuidString).m4a")
        let testData = "test audio data".data(using: .utf8)!
        try? testData.write(to: audioURL)
        return audioURL
    }
    
    private func createTestHeartbeat(promptId: UUID? = nil, audioURL: URL? = nil) -> TelemetryHeartbeat {
        let pid = promptId ?? UUID()
        let audio = audioURL ?? createTestAudioFile()
        
        let location = CLLocation(
            coordinate: CLLocationCoordinate2D(
                latitude: Double.random(in: -90...90),
                longitude: Double.random(in: -180...180)
            ),
            altitude: Double.random(in: 0...1000),
            horizontalAccuracy: Double.random(in: 5...50),
            verticalAccuracy: Double.random(in: 5...50),
            timestamp: Date()
        )
        let locationSnapshot = LocationSnapshot(locations: [location])
        
        let heartRate = Double.random(in: 30...220)
        let reading = BiometricReading(timestamp: Date(), heartRate: heartRate)
        let biometricSnapshot = BiometricSnapshot(readings: [reading])
        
        return TelemetryHeartbeat(
            promptId: pid,
            promptText: "Test Prompt",
            audioFileURL: audio,
            audioDuration: Double.random(in: 3.0...300.0),
            locationSnapshot: locationSnapshot,
            biometricSnapshot: biometricSnapshot
        )
    }
    
    // MARK: - Property 5: Prompt Uniqueness
    // **Validates: Requirements 7.3, 19.4, 20.4**
    
    func testProperty5_PromptUniqueness() async throws {
        // Property: At most one TelemetryHeartbeat exists per promptId at any given time
        
        for _ in 0..<propertyTestIterations {
            // Generate a random promptId
            let promptId = UUID()
            
            // Create and save first heartbeat
            let heartbeat1 = createTestHeartbeat(promptId: promptId)
            try await storageManager.save(heartbeat1)
            
            // Verify first heartbeat exists
            let fetched1 = try await storageManager.fetch(promptId: promptId)
            XCTAssertNotNil(fetched1, "First heartbeat should exist")
            XCTAssertEqual(fetched1?.id, heartbeat1.id, "First heartbeat ID should match")
            
            // Create and save second heartbeat with same promptId
            let heartbeat2 = createTestHeartbeat(promptId: promptId)
            try await storageManager.save(heartbeat2)
            
            // Verify only second heartbeat exists (first was replaced)
            let fetched2 = try await storageManager.fetch(promptId: promptId)
            XCTAssertNotNil(fetched2, "Second heartbeat should exist")
            XCTAssertEqual(fetched2?.id, heartbeat2.id, "Second heartbeat ID should match")
            XCTAssertNotEqual(fetched2?.id, heartbeat1.id, "First heartbeat should be replaced")
            
            // Verify only one heartbeat exists for this promptId
            let allHeartbeats = try await storageManager.fetchAll()
            let matchingHeartbeats = allHeartbeats.filter { $0.promptId == promptId }
            XCTAssertEqual(matchingHeartbeats.count, 1, 
                "At most one heartbeat should exist per promptId")
            
            // Clean up for next iteration
            try await storageManager.delete(heartbeat2.id)
        }
    }
    
    // MARK: - Property 8: File Persistence
    // **Validates: Requirements 6.5, 7.2, 20.1, 20.2**
    
    func testProperty8_FilePersistence() async throws {
        // Property: For any saved TelemetryHeartbeat, the audio file exists at correct path
        
        for _ in 0..<propertyTestIterations {
            // Create and save heartbeat
            let heartbeat = createTestHeartbeat()
            try await storageManager.save(heartbeat)
            
            // Fetch the saved heartbeat
            let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
            XCTAssertNotNil(fetched, "Heartbeat should be retrievable")
            
            // Verify audio file exists
            let audioFileExists = fileManager.fileExists(atPath: fetched!.audioFileURL.path)
            XCTAssertTrue(audioFileExists, 
                "Audio file must exist at audioFileURL path")
            
            // Verify audio file is readable
            let isReadable = fileManager.isReadableFile(atPath: fetched!.audioFileURL.path)
            XCTAssertTrue(isReadable, 
                "Audio file must be readable")
            
            // Verify path format: documents/heartbeats/{heartbeatId}/audio.m4a
            let expectedPathComponent = "heartbeats/\(heartbeat.id.uuidString)/audio.m4a"
            XCTAssertTrue(fetched!.audioFileURL.path.contains(expectedPathComponent),
                "Audio file must be at path documents/heartbeats/{heartbeatId}/audio.m4a")
            
            // Clean up
            try await storageManager.delete(heartbeat.id)
        }
    }
    
    // MARK: - Property 12: Storage Round-Trip
    // **Validates: Requirements 7.1, 7.4**
    
    func testProperty12_StorageRoundTrip() async throws {
        // Property: Saving then fetching a heartbeat returns equivalent data
        
        for _ in 0..<propertyTestIterations {
            // Create heartbeat with random data
            let originalHeartbeat = createTestHeartbeat()
            
            // Save heartbeat
            try await storageManager.save(originalHeartbeat)
            
            // Fetch heartbeat
            let fetchedHeartbeat = try await storageManager.fetch(promptId: originalHeartbeat.promptId)
            XCTAssertNotNil(fetchedHeartbeat, "Fetched heartbeat should not be nil")
            
            // Verify all data is preserved
            XCTAssertEqual(fetchedHeartbeat?.id, originalHeartbeat.id,
                "Heartbeat ID must be preserved")
            XCTAssertEqual(fetchedHeartbeat?.promptId, originalHeartbeat.promptId,
                "Prompt ID must be preserved")
            XCTAssertEqual(fetchedHeartbeat?.promptText, originalHeartbeat.promptText,
                "Prompt text must be preserved")
            XCTAssertEqual(fetchedHeartbeat?.audioDuration, originalHeartbeat.audioDuration,
                "Audio duration must be preserved")
            XCTAssertEqual(fetchedHeartbeat?.isSynced, originalHeartbeat.isSynced,
                "Sync status must be preserved")
            
            // Verify location data is preserved
            XCTAssertEqual(
                fetchedHeartbeat?.locationSnapshot.startLocation.latitude,
                originalHeartbeat.locationSnapshot.startLocation.latitude,
                accuracy: 0.000001,
                "Start location latitude must be preserved"
            )
            XCTAssertEqual(
                fetchedHeartbeat?.locationSnapshot.startLocation.longitude,
                originalHeartbeat.locationSnapshot.startLocation.longitude,
                accuracy: 0.000001,
                "Start location longitude must be preserved"
            )
            
            // Verify biometric data is preserved
            XCTAssertEqual(
                fetchedHeartbeat?.biometricSnapshot.averageHeartRate,
                originalHeartbeat.biometricSnapshot.averageHeartRate,
                accuracy: 0.01,
                "Average heart rate must be preserved"
            )
            
            // Clean up
            try await storageManager.delete(originalHeartbeat.id)
        }
    }
    
    // MARK: - Property 13: Deletion Completeness
    // **Validates: Requirements 7.6, 15.4, 20.5**
    
    func testProperty13_DeletionCompleteness() async throws {
        // Property: Deleting a heartbeat removes both data and audio file
        
        for _ in 0..<propertyTestIterations {
            // Create and save heartbeat
            let heartbeat = createTestHeartbeat()
            try await storageManager.save(heartbeat)
            
            // Get the audio file path before deletion
            let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
            let audioFilePath = fetched!.audioFileURL.path
            
            // Verify audio file exists before deletion
            XCTAssertTrue(fileManager.fileExists(atPath: audioFilePath),
                "Audio file should exist before deletion")
            
            // Delete heartbeat
            try await storageManager.delete(heartbeat.id)
            
            // Verify heartbeat data is removed
            let fetchedAfterDelete = try await storageManager.fetch(promptId: heartbeat.promptId)
            XCTAssertNil(fetchedAfterDelete,
                "Heartbeat data must be completely removed after deletion")
            
            // Verify audio file is removed
            let audioFileExistsAfterDelete = fileManager.fileExists(atPath: audioFilePath)
            XCTAssertFalse(audioFileExistsAfterDelete,
                "Audio file must be completely removed after deletion")
            
            // Verify heartbeat directory is removed
            let heartbeatDirectory = audioFilePath.replacingOccurrences(of: "/audio.m4a", with: "")
            let directoryExistsAfterDelete = fileManager.fileExists(atPath: heartbeatDirectory)
            XCTAssertFalse(directoryExistsAfterDelete,
                "Heartbeat directory must be completely removed after deletion")
        }
    }
    
    // MARK: - Property 24: Storage Quota Enforcement
    // **Validates: Requirement 15.2**
    
    func testProperty24_StorageQuotaEnforcement() async throws {
        // Property: Save operations fail when total storage would exceed 100MB
        
        // Test 1: Verify quota is 100MB
        let quota = storageManager.getStorageQuota()
        XCTAssertEqual(quota, 100 * 1024 * 1024, "Storage quota must be 100MB")
        
        // Test 2: Verify storage tracking works
        let heartbeat1 = createTestHeartbeat()
        try await storageManager.save(heartbeat1)
        
        let usageAfterOne = try await storageManager.getTotalStorageUsage()
        XCTAssertGreaterThan(usageAfterOne, 0, "Storage usage should increase after save")
        
        // Test 3: Verify multiple saves accumulate storage
        let heartbeat2 = createTestHeartbeat()
        try await storageManager.save(heartbeat2)
        
        let usageAfterTwo = try await storageManager.getTotalStorageUsage()
        XCTAssertGreaterThan(usageAfterTwo, usageAfterOne, 
            "Storage usage should increase with each save")
        
        // Test 4: Verify deletion reduces storage
        try await storageManager.delete(heartbeat1.id)
        let usageAfterDelete = try await storageManager.getTotalStorageUsage()
        XCTAssertLessThan(usageAfterDelete, usageAfterTwo,
            "Storage usage should decrease after deletion")
        
        // Test 5: Verify replacement doesn't double storage
        let promptId = UUID()
        let heartbeat3 = createTestHeartbeat(promptId: promptId)
        try await storageManager.save(heartbeat3)
        
        let usageBeforeReplace = try await storageManager.getTotalStorageUsage()
        
        let heartbeat4 = createTestHeartbeat(promptId: promptId)
        try await storageManager.save(heartbeat4)
        
        let usageAfterReplace = try await storageManager.getTotalStorageUsage()
        XCTAssertEqual(usageBeforeReplace, usageAfterReplace, accuracy: 1000,
            "Replacing heartbeat should not increase storage significantly")
        
        // Test 6: Verify approaching limit detection
        let isApproaching = try await storageManager.isApproachingStorageLimit()
        // With small test files, we shouldn't be approaching the limit
        XCTAssertFalse(isApproaching, 
            "Small test files should not trigger approaching limit warning")
        
        // Clean up
        try await storageManager.delete(heartbeat2.id)
        try await storageManager.delete(heartbeat4.id)
        
        // Test 7: Verify quota enforcement with large file
        // Create a file that would exceed quota
        let largeAudioURL = testDirectory.appendingPathComponent("large_audio.m4a")
        let largeData = Data(repeating: 0, count: 101 * 1024 * 1024) // 101MB
        try largeData.write(to: largeAudioURL)
        
        let largeHeartbeat = createTestHeartbeat(audioURL: largeAudioURL)
        
        do {
            try await storageManager.save(largeHeartbeat)
            XCTFail("Save should fail when file would exceed storage quota")
        } catch StorageError.storageQuotaExceeded {
            // Expected error - quota enforcement is working
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }
    
    // MARK: - Property 26: File Protection Attributes
    // **Validates: Requirement 7.7**
    
    func testProperty26_FileProtectionAttributes() async throws {
        // Property: All saved audio files have complete file protection for encryption at rest
        
        for _ in 0..<propertyTestIterations {
            // Create and save heartbeat
            let heartbeat = createTestHeartbeat()
            try await storageManager.save(heartbeat)
            
            // Fetch heartbeat to get permanent audio file path
            let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
            XCTAssertNotNil(fetched, "Heartbeat should be retrievable")
            
            let audioFilePath = fetched!.audioFileURL.path
            
            // Get file attributes
            let attributes = try fileManager.attributesOfItem(atPath: audioFilePath)
            let protection = attributes[.protectionKey] as? FileProtectionType
            
            // Verify complete file protection is set
            XCTAssertEqual(protection, .complete,
                "Audio file must have complete file protection for encryption at rest")
            
            // Also verify metadata file has protection
            let metadataPath = audioFilePath.replacingOccurrences(of: "audio.m4a", with: "metadata.json")
            if fileManager.fileExists(atPath: metadataPath) {
                let metadataAttributes = try fileManager.attributesOfItem(atPath: metadataPath)
                let metadataProtection = metadataAttributes[.protectionKey] as? FileProtectionType
                XCTAssertEqual(metadataProtection, .complete,
                    "Metadata file must have complete file protection")
            }
            
            // Clean up
            try await storageManager.delete(heartbeat.id)
        }
    }
    
    // MARK: - Property 27: Source File Validation
    // **Validates: Requirement 20.3**
    
    func testProperty27_SourceFileValidation() async throws {
        // Property: Save operation validates source file exists and is readable
        
        for _ in 0..<propertyTestIterations {
            // Test 1: Non-existent source file
            let nonExistentURL = testDirectory.appendingPathComponent("nonexistent_\(UUID().uuidString).m4a")
            let heartbeatWithMissingFile = createTestHeartbeat(audioURL: nonExistentURL)
            
            do {
                try await storageManager.save(heartbeatWithMissingFile)
                XCTFail("Save should throw error when source file does not exist")
            } catch StorageError.audioFileNotFound {
                // Expected error
            } catch {
                XCTFail("Unexpected error type: \(error)")
            }
            
            // Test 2: Valid source file
            let validURL = createTestAudioFile()
            let heartbeatWithValidFile = createTestHeartbeat(audioURL: validURL)
            
            // This should succeed
            try await storageManager.save(heartbeatWithValidFile)
            
            // Verify it was saved
            let fetched = try await storageManager.fetch(promptId: heartbeatWithValidFile.promptId)
            XCTAssertNotNil(fetched, "Heartbeat with valid source file should be saved")
            
            // Clean up
            try await storageManager.delete(heartbeatWithValidFile.id)
        }
    }
    
    // MARK: - Additional Property Tests
    
    func testProperty_MultiplePromptsIndependence() async throws {
        // Property: Multiple heartbeats with different promptIds are stored independently
        
        for _ in 0..<10 {
            let promptIds = (0..<4).map { _ in UUID() }
            let heartbeats = promptIds.map { createTestHeartbeat(promptId: $0) }
            
            // Save all heartbeats
            for heartbeat in heartbeats {
                try await storageManager.save(heartbeat)
            }
            
            // Verify each can be fetched independently
            for (index, promptId) in promptIds.enumerated() {
                let fetched = try await storageManager.fetch(promptId: promptId)
                XCTAssertNotNil(fetched, "Each heartbeat should be independently retrievable")
                XCTAssertEqual(fetched?.id, heartbeats[index].id,
                    "Fetched heartbeat should match saved heartbeat")
            }
            
            // Verify all exist in fetchAll
            let allHeartbeats = try await storageManager.fetchAll()
            XCTAssertGreaterThanOrEqual(allHeartbeats.count, heartbeats.count,
                "All saved heartbeats should be retrievable")
            
            // Clean up
            for heartbeat in heartbeats {
                try await storageManager.delete(heartbeat.id)
            }
        }
    }
    
    func testProperty_ConcurrentSaveOperations() async throws {
        // Property: Multiple concurrent save operations complete successfully
        
        let heartbeats = (0..<5).map { _ in createTestHeartbeat() }
        
        // Save all heartbeats concurrently
        await withTaskGroup(of: Void.self) { group in
            for heartbeat in heartbeats {
                group.addTask {
                    try? await self.storageManager.save(heartbeat)
                }
            }
        }
        
        // Verify all were saved
        for heartbeat in heartbeats {
            let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
            XCTAssertNotNil(fetched, "Concurrently saved heartbeat should be retrievable")
        }
        
        // Clean up
        for heartbeat in heartbeats {
            try await storageManager.delete(heartbeat.id)
        }
    }
}
