//
//  StorageManagerTests.swift
//  StepByStep Dating Tests
//
//  Unit tests for StorageManager
//

import XCTest
import CoreLocation
@testable import PerformanceLedgerWatch_Watch_App

final class StorageManagerTests: XCTestCase {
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
    
    func createTestAudioFile() -> URL {
        let audioURL = testDirectory.appendingPathComponent("test_audio.m4a")
        let testData = "test audio data".data(using: .utf8)!
        try? testData.write(to: audioURL)
        return audioURL
    }
    
    func createTestHeartbeat(promptId: UUID? = nil, audioURL: URL? = nil) -> TelemetryHeartbeat {
        let pid = promptId ?? UUID()
        let audio = audioURL ?? createTestAudioFile()
        
        let location = CLLocation(latitude: 37.7749, longitude: -122.4194)
        let locationSnapshot = LocationSnapshot(locations: [location])
        
        let reading = BiometricReading(timestamp: Date(), heartRate: 75.0)
        let biometricSnapshot = BiometricSnapshot(readings: [reading])
        
        return TelemetryHeartbeat(
            promptId: pid,
            promptText: "Test Prompt",
            audioFileURL: audio,
            audioDuration: 30.0,
            locationSnapshot: locationSnapshot,
            biometricSnapshot: biometricSnapshot
        )
    }
    
    // MARK: - Save Tests
    
    func testSaveHeartbeat() async throws {
        // Given
        let heartbeat = createTestHeartbeat()
        
        // When
        try await storageManager.save(heartbeat)
        
        // Then
        let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
        XCTAssertNotNil(fetched)
        XCTAssertEqual(fetched?.id, heartbeat.id)
        XCTAssertEqual(fetched?.promptId, heartbeat.promptId)
        XCTAssertEqual(fetched?.promptText, heartbeat.promptText)
        XCTAssertEqual(fetched?.audioDuration, heartbeat.audioDuration)
    }
    
    func testSaveHeartbeatCopiesAudioFile() async throws {
        // Given
        let audioURL = createTestAudioFile()
        let heartbeat = createTestHeartbeat(audioURL: audioURL)
        
        // When
        try await storageManager.save(heartbeat)
        
        // Then
        let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
        XCTAssertNotNil(fetched)
        
        // Verify audio file exists at permanent location
        let expectedPath = "heartbeats/\(heartbeat.id.uuidString)/audio.m4a"
        XCTAssertTrue(fetched?.audioFileURL.path.contains(expectedPath) ?? false)
        XCTAssertTrue(fileManager.fileExists(atPath: fetched!.audioFileURL.path))
    }
    
    func testSaveHeartbeatAppliesFileProtection() async throws {
        // Given
        let heartbeat = createTestHeartbeat()
        
        // When
        try await storageManager.save(heartbeat)
        
        // Then
        let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
        let attributes = try fileManager.attributesOfItem(atPath: fetched!.audioFileURL.path)
        let protection = attributes[.protectionKey] as? FileProtectionType
        XCTAssertEqual(protection, .complete)
    }
    
    func testSaveReplacesExistingHeartbeatWithSamePromptId() async throws {
        // Given
        let promptId = UUID()
        let heartbeat1 = createTestHeartbeat(promptId: promptId)
        let heartbeat2 = createTestHeartbeat(promptId: promptId)
        
        // When
        try await storageManager.save(heartbeat1)
        try await storageManager.save(heartbeat2)
        
        // Then
        let fetched = try await storageManager.fetch(promptId: promptId)
        XCTAssertEqual(fetched?.id, heartbeat2.id)
        
        // Verify only one heartbeat exists for this prompt
        let allHeartbeats = try await storageManager.fetchAll()
        let matchingHeartbeats = allHeartbeats.filter { $0.promptId == promptId }
        XCTAssertEqual(matchingHeartbeats.count, 1)
    }
    
    func testSaveThrowsErrorWhenAudioFileNotFound() async {
        // Given
        let nonExistentURL = testDirectory.appendingPathComponent("nonexistent.m4a")
        let heartbeat = createTestHeartbeat(audioURL: nonExistentURL)
        
        // When/Then
        do {
            try await storageManager.save(heartbeat)
            XCTFail("Expected error to be thrown")
        } catch StorageError.audioFileNotFound {
            // Expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Fetch Tests
    
    func testFetchReturnsNilForNonExistentPrompt() async throws {
        // Given
        let nonExistentPromptId = UUID()
        
        // When
        let result = try await storageManager.fetch(promptId: nonExistentPromptId)
        
        // Then
        XCTAssertNil(result)
    }
    
    func testFetchAllReturnsEmptyArrayWhenNoHeartbeats() async throws {
        // When
        let result = try await storageManager.fetchAll()
        
        // Then
        XCTAssertTrue(result.isEmpty)
    }
    
    func testFetchAllReturnsAllSavedHeartbeats() async throws {
        // Given
        let heartbeat1 = createTestHeartbeat()
        let heartbeat2 = createTestHeartbeat()
        let heartbeat3 = createTestHeartbeat()
        
        // When
        try await storageManager.save(heartbeat1)
        try await storageManager.save(heartbeat2)
        try await storageManager.save(heartbeat3)
        
        // Then
        let allHeartbeats = try await storageManager.fetchAll()
        XCTAssertEqual(allHeartbeats.count, 3)
        
        let ids = allHeartbeats.map { $0.id }
        XCTAssertTrue(ids.contains(heartbeat1.id))
        XCTAssertTrue(ids.contains(heartbeat2.id))
        XCTAssertTrue(ids.contains(heartbeat3.id))
    }
    
    // MARK: - Delete Tests
    
    func testDeleteRemovesHeartbeatAndAudioFile() async throws {
        // Given
        let heartbeat = createTestHeartbeat()
        try await storageManager.save(heartbeat)
        
        let audioPath = (try await storageManager.fetch(promptId: heartbeat.promptId))!.audioFileURL.path
        XCTAssertTrue(fileManager.fileExists(atPath: audioPath))
        
        // When
        try await storageManager.delete(heartbeat.id)
        
        // Then
        let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
        XCTAssertNil(fetched)
        XCTAssertFalse(fileManager.fileExists(atPath: audioPath))
    }
    
    func testDeleteThrowsErrorForNonExistentHeartbeat() async {
        // Given
        let nonExistentId = UUID()
        
        // When/Then
        do {
            try await storageManager.delete(nonExistentId)
            XCTFail("Expected error to be thrown")
        } catch StorageError.heartbeatNotFound {
            // Expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Update Sync Status Tests
    
    func testUpdateSyncStatusChangesStatus() async throws {
        // Given
        let heartbeat = createTestHeartbeat()
        try await storageManager.save(heartbeat)
        
        // When
        try await storageManager.updateSyncStatus(heartbeat.id, synced: true)
        
        // Then
        let fetched = try await storageManager.fetch(promptId: heartbeat.promptId)
        XCTAssertTrue(fetched?.isSynced ?? false)
    }
    
    func testUpdateSyncStatusThrowsErrorForNonExistentHeartbeat() async {
        // Given
        let nonExistentId = UUID()
        
        // When/Then
        do {
            try await storageManager.updateSyncStatus(nonExistentId, synced: true)
            XCTFail("Expected error to be thrown")
        } catch StorageError.heartbeatNotFound {
            // Expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Edge Cases
    
    func testMultipleSaveAndFetchOperations() async throws {
        // Given
        let promptIds = (0..<4).map { _ in UUID() }
        let heartbeats = promptIds.map { createTestHeartbeat(promptId: $0) }
        
        // When - Save all
        for heartbeat in heartbeats {
            try await storageManager.save(heartbeat)
        }
        
        // Then - Fetch all individually
        for (index, promptId) in promptIds.enumerated() {
            let fetched = try await storageManager.fetch(promptId: promptId)
            XCTAssertNotNil(fetched)
            XCTAssertEqual(fetched?.id, heartbeats[index].id)
        }
        
        // Fetch all at once
        let allHeartbeats = try await storageManager.fetchAll()
        XCTAssertEqual(allHeartbeats.count, 4)
    }
    
    // MARK: - Storage Quota Tests
    
    func testGetStorageQuotaReturns100MB() {
        // When
        let quota = storageManager.getStorageQuota()
        
        // Then
        XCTAssertEqual(quota, 100 * 1024 * 1024) // 100MB in bytes
    }
    
    func testGetTotalStorageUsageReturnsZeroWhenEmpty() async throws {
        // When
        let usage = try await storageManager.getTotalStorageUsage()
        
        // Then
        XCTAssertEqual(usage, 0)
    }
    
    func testGetTotalStorageUsageCalculatesCorrectly() async throws {
        // Given
        let heartbeat = createTestHeartbeat()
        try await storageManager.save(heartbeat)
        
        // When
        let usage = try await storageManager.getTotalStorageUsage()
        
        // Then
        XCTAssertGreaterThan(usage, 0)
        // Should include both audio file and metadata
    }
    
    func testIsApproachingStorageLimitReturnsFalseWhenEmpty() async throws {
        // When
        let approaching = try await storageManager.isApproachingStorageLimit()
        
        // Then
        XCTAssertFalse(approaching)
    }
    
    func testStorageQuotaEnforcementThrowsErrorWhenExceeded() async throws {
        // Given - Create a large audio file that exceeds quota
        let largeAudioURL = testDirectory.appendingPathComponent("large_audio.m4a")
        let largeData = Data(repeating: 0, count: 101 * 1024 * 1024) // 101MB
        try largeData.write(to: largeAudioURL)
        
        let heartbeat = createTestHeartbeat(audioURL: largeAudioURL)
        
        // When/Then
        do {
            try await storageManager.save(heartbeat)
            XCTFail("Expected storageQuotaExceeded error")
        } catch StorageError.storageQuotaExceeded {
            // Expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    func testStorageQuotaAllowsReplacementWithinLimit() async throws {
        // Given - Create two heartbeats with same promptId
        let promptId = UUID()
        let audioURL1 = createTestAudioFile()
        let audioURL2 = createTestAudioFile()
        
        let heartbeat1 = createTestHeartbeat(promptId: promptId, audioURL: audioURL1)
        let heartbeat2 = createTestHeartbeat(promptId: promptId, audioURL: audioURL2)
        
        // When - Save first heartbeat
        try await storageManager.save(heartbeat1)
        let usageAfterFirst = try await storageManager.getTotalStorageUsage()
        
        // Then - Replace with second heartbeat should succeed
        try await storageManager.save(heartbeat2)
        let usageAfterSecond = try await storageManager.getTotalStorageUsage()
        
        // Usage should be similar (one file replaced)
        XCTAssertEqual(usageAfterFirst, usageAfterSecond, accuracy: 1000) // Within 1KB
    }
    
    func testDeleteReducesStorageUsage() async throws {
        // Given
        let heartbeat = createTestHeartbeat()
        try await storageManager.save(heartbeat)
        
        let usageBeforeDelete = try await storageManager.getTotalStorageUsage()
        XCTAssertGreaterThan(usageBeforeDelete, 0)
        
        // When
        try await storageManager.delete(heartbeat.id)
        
        // Then
        let usageAfterDelete = try await storageManager.getTotalStorageUsage()
        XCTAssertEqual(usageAfterDelete, 0)
    }
}
