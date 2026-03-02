//
//  StorageManager.swift
//  StepByStep Dating
//
//  Manages persistence of telemetry heartbeats to local storage with encryption
//

import Foundation

enum StorageError: Error {
    case audioFileNotFound
    case audioFileNotReadable
    case heartbeatNotFound
    case encodingFailed
    case decodingFailed
    case fileOperationFailed
    case invalidPromptId
    case insufficientSpace
    case storageQuotaExceeded
}

protocol StorageManagerProtocol {
    func save(_ heartbeat: TelemetryHeartbeat) async throws
    func fetch(promptId: UUID) async throws -> TelemetryHeartbeat?
    func fetchAll() async throws -> [TelemetryHeartbeat]
    func delete(_ heartbeatId: UUID) async throws
    func updateSyncStatus(_ heartbeatId: UUID, synced: Bool) async throws
    func getTotalStorageUsage() async throws -> Int64
    func getStorageQuota() -> Int64
    func isApproachingStorageLimit() async throws -> Bool
}

class StorageManager: StorageManagerProtocol {
    private let fileManager: FileManager
    private let documentsDirectory: URL
    private let heartbeatsDirectory: URL
    private let indexFileName = "heartbeats_index.json"
    
    // Storage quota: 100MB maximum
    private let storageQuota: Int64 = 100 * 1024 * 1024 // 100MB in bytes
    private let storageWarningThreshold: Double = 0.8 // Warn at 80% usage
    
    // In-memory index mapping promptId to heartbeatId for quick lookups
    private var promptIndex: [UUID: UUID] = [:]
    
    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        
        // Get documents directory
        self.documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.heartbeatsDirectory = documentsDirectory.appendingPathComponent("heartbeats")
        
        // Create heartbeats directory if it doesn't exist
        try? fileManager.createDirectory(at: heartbeatsDirectory, withIntermediateDirectories: true)
        
        // Load index
        loadIndex()
    }
    
    // MARK: - Public Methods
    
    /// Save a telemetry heartbeat to local storage
    /// Replaces existing heartbeat if one exists with the same promptId
    func save(_ heartbeat: TelemetryHeartbeat) async throws {
        // Validate audio file exists and is readable
        guard fileManager.fileExists(atPath: heartbeat.audioFileURL.path) else {
            throw StorageError.audioFileNotFound
        }
        
        guard fileManager.isReadableFile(atPath: heartbeat.audioFileURL.path) else {
            throw StorageError.audioFileNotReadable
        }
        
        // Calculate size of new audio file
        let audioFileAttributes = try fileManager.attributesOfItem(atPath: heartbeat.audioFileURL.path)
        let newAudioFileSize = audioFileAttributes[.size] as? Int64 ?? 0
        
        // Calculate current storage usage
        let currentUsage = try await getTotalStorageUsage()
        
        // If replacing existing heartbeat, subtract its size from current usage
        var adjustedUsage = currentUsage
        if let existingHeartbeatId = promptIndex[heartbeat.promptId] {
            let existingSize = try await getHeartbeatSize(existingHeartbeatId)
            adjustedUsage -= existingSize
        }
        
        // Check if adding new file would exceed quota
        let projectedUsage = adjustedUsage + newAudioFileSize
        if projectedUsage > storageQuota {
            throw StorageError.storageQuotaExceeded
        }
        
        // Check if a heartbeat already exists for this promptId
        if let existingHeartbeatId = promptIndex[heartbeat.promptId] {
            // Delete the existing heartbeat
            try await delete(existingHeartbeatId)
        }
        
        // Create directory for this heartbeat
        let heartbeatDirectory = heartbeatsDirectory.appendingPathComponent(heartbeat.id.uuidString)
        try fileManager.createDirectory(at: heartbeatDirectory, withIntermediateDirectories: true)
        
        // Copy audio file to permanent location
        let permanentAudioURL = heartbeatDirectory.appendingPathComponent("audio.m4a")
        
        // If file already exists at destination, remove it first
        if fileManager.fileExists(atPath: permanentAudioURL.path) {
            try fileManager.removeItem(at: permanentAudioURL)
        }
        
        try fileManager.copyItem(at: heartbeat.audioFileURL, to: permanentAudioURL)
        
        // Apply complete file protection for encryption at rest
        try fileManager.setAttributes(
            [.protectionKey: FileProtectionType.complete],
            ofItemAtPath: permanentAudioURL.path
        )
        
        // Create updated heartbeat with permanent audio URL while preserving ID and timestamps
        var updatedHeartbeat = heartbeat
        // We need to use a workaround since audioFileURL is let - encode/decode with modified URL
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        var heartbeatData = try encoder.encode(heartbeat)
        
        // Decode to dictionary, update URL, re-encode
        var heartbeatDict = try JSONSerialization.jsonObject(with: heartbeatData) as! [String: Any]
        heartbeatDict["audioFileURL"] = permanentAudioURL.absoluteString
        heartbeatData = try JSONSerialization.data(withJSONObject: heartbeatDict)
        
        // Save heartbeat metadata as JSON
        let metadataURL = heartbeatDirectory.appendingPathComponent("metadata.json")
        try heartbeatData.write(to: metadataURL)
        
        // Apply complete file protection to metadata
        try fileManager.setAttributes(
            [.protectionKey: FileProtectionType.complete],
            ofItemAtPath: metadataURL.path
        )
        
        // Update index
        promptIndex[heartbeat.promptId] = heartbeat.id
        try saveIndex()
    }
    
    /// Fetch a heartbeat for a specific prompt
    func fetch(promptId: UUID) async throws -> TelemetryHeartbeat? {
        guard let heartbeatId = promptIndex[promptId] else {
            return nil
        }
        
        let heartbeatDirectory = heartbeatsDirectory.appendingPathComponent(heartbeatId.uuidString)
        let metadataURL = heartbeatDirectory.appendingPathComponent("metadata.json")
        
        guard fileManager.fileExists(atPath: metadataURL.path) else {
            // Index is out of sync, remove from index
            promptIndex.removeValue(forKey: promptId)
            try? saveIndex()
            return nil
        }
        
        let data = try Data(contentsOf: metadataURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        guard let heartbeat = try? decoder.decode(TelemetryHeartbeat.self, from: data) else {
            throw StorageError.decodingFailed
        }
        
        return heartbeat
    }
    
    /// Fetch all saved heartbeats
    func fetchAll() async throws -> [TelemetryHeartbeat] {
        var heartbeats: [TelemetryHeartbeat] = []
        
        guard let directories = try? fileManager.contentsOfDirectory(
            at: heartbeatsDirectory,
            includingPropertiesForKeys: nil
        ) else {
            return []
        }
        
        for directory in directories {
            let metadataURL = directory.appendingPathComponent("metadata.json")
            
            guard fileManager.fileExists(atPath: metadataURL.path) else {
                continue
            }
            
            if let data = try? Data(contentsOf: metadataURL) {
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                
                if let heartbeat = try? decoder.decode(TelemetryHeartbeat.self, from: data) {
                    heartbeats.append(heartbeat)
                }
            }
        }
        
        return heartbeats
    }
    
    /// Delete a heartbeat and its associated audio file
    func delete(_ heartbeatId: UUID) async throws {
        let heartbeatDirectory = heartbeatsDirectory.appendingPathComponent(heartbeatId.uuidString)
        
        guard fileManager.fileExists(atPath: heartbeatDirectory.path) else {
            throw StorageError.heartbeatNotFound
        }
        
        // Load heartbeat to get promptId for index cleanup
        let metadataURL = heartbeatDirectory.appendingPathComponent("metadata.json")
        if let data = try? Data(contentsOf: metadataURL) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            if let heartbeat = try? decoder.decode(TelemetryHeartbeat.self, from: data) {
                // Remove from index
                promptIndex.removeValue(forKey: heartbeat.promptId)
                try? saveIndex()
            }
        }
        
        // Remove entire heartbeat directory (includes audio file and metadata)
        try fileManager.removeItem(at: heartbeatDirectory)
    }
    
    /// Update the sync status of a heartbeat
    func updateSyncStatus(_ heartbeatId: UUID, synced: Bool) async throws {
        let heartbeatDirectory = heartbeatsDirectory.appendingPathComponent(heartbeatId.uuidString)
        let metadataURL = heartbeatDirectory.appendingPathComponent("metadata.json")
        
        guard fileManager.fileExists(atPath: metadataURL.path) else {
            throw StorageError.heartbeatNotFound
        }
        
        let data = try Data(contentsOf: metadataURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        guard var heartbeat = try? decoder.decode(TelemetryHeartbeat.self, from: data) else {
            throw StorageError.decodingFailed
        }
        
        // Update sync status
        heartbeat.isSynced = synced
        
        // Save updated heartbeat
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        guard let updatedData = try? encoder.encode(heartbeat) else {
            throw StorageError.encodingFailed
        }
        
        try updatedData.write(to: metadataURL)
    }
    
    /// Get total storage usage for all heartbeats in bytes
    func getTotalStorageUsage() async throws -> Int64 {
        var totalSize: Int64 = 0
        
        guard let directories = try? fileManager.contentsOfDirectory(
            at: heartbeatsDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]
        ) else {
            return 0
        }
        
        for directory in directories {
            let size = try await getHeartbeatSize(UUID(uuidString: directory.lastPathComponent) ?? UUID())
            totalSize += size
        }
        
        return totalSize
    }
    
    /// Get the storage quota in bytes (100MB)
    func getStorageQuota() -> Int64 {
        return storageQuota
    }
    
    /// Check if storage usage is approaching the limit (>80%)
    func isApproachingStorageLimit() async throws -> Bool {
        let currentUsage = try await getTotalStorageUsage()
        let usagePercentage = Double(currentUsage) / Double(storageQuota)
        return usagePercentage >= storageWarningThreshold
    }
    
    // MARK: - Private Methods
    
    /// Calculate the total size of a heartbeat (audio file + metadata)
    private func getHeartbeatSize(_ heartbeatId: UUID) async throws -> Int64 {
        let heartbeatDirectory = heartbeatsDirectory.appendingPathComponent(heartbeatId.uuidString)
        
        guard fileManager.fileExists(atPath: heartbeatDirectory.path) else {
            return 0
        }
        
        var totalSize: Int64 = 0
        
        // Get size of audio file
        let audioURL = heartbeatDirectory.appendingPathComponent("audio.m4a")
        if fileManager.fileExists(atPath: audioURL.path) {
            let audioAttributes = try fileManager.attributesOfItem(atPath: audioURL.path)
            totalSize += audioAttributes[.size] as? Int64 ?? 0
        }
        
        // Get size of metadata file
        let metadataURL = heartbeatDirectory.appendingPathComponent("metadata.json")
        if fileManager.fileExists(atPath: metadataURL.path) {
            let metadataAttributes = try fileManager.attributesOfItem(atPath: metadataURL.path)
            totalSize += metadataAttributes[.size] as? Int64 ?? 0
        }
        
        return totalSize
    }
    
    private func loadIndex() {
        let indexURL = documentsDirectory.appendingPathComponent(indexFileName)
        
        guard fileManager.fileExists(atPath: indexURL.path),
              let data = try? Data(contentsOf: indexURL),
              let index = try? JSONDecoder().decode([UUID: UUID].self, from: data) else {
            // No index exists or failed to load, rebuild from filesystem
            rebuildIndex()
            return
        }
        
        promptIndex = index
    }
    
    private func saveIndex() throws {
        let indexURL = documentsDirectory.appendingPathComponent(indexFileName)
        let data = try JSONEncoder().encode(promptIndex)
        try data.write(to: indexURL)
    }
    
    private func rebuildIndex() {
        promptIndex.removeAll()
        
        guard let directories = try? fileManager.contentsOfDirectory(
            at: heartbeatsDirectory,
            includingPropertiesForKeys: nil
        ) else {
            return
        }
        
        for directory in directories {
            let metadataURL = directory.appendingPathComponent("metadata.json")
            
            guard fileManager.fileExists(atPath: metadataURL.path),
                  let data = try? Data(contentsOf: metadataURL) else {
                continue
            }
            
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            if let heartbeat = try? decoder.decode(TelemetryHeartbeat.self, from: data) {
                promptIndex[heartbeat.promptId] = heartbeat.id
            }
        }
        
        try? saveIndex()
    }
}
