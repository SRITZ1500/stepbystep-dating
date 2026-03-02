//
//  TelemetryHeartbeat.swift
//  StepByStep Dating
//
//  Core data model representing a complete telemetry heartbeat with audio, location, and biometric data
//

import Foundation

struct TelemetryHeartbeat: Identifiable, Codable, Equatable {
    let id: UUID
    let promptId: UUID
    let promptText: String
    let timestamp: Date
    
    // Audio data
    let audioFileURL: URL
    let audioDuration: TimeInterval
    
    // Location data
    let locationSnapshot: LocationSnapshot
    
    // Biometric data
    let biometricSnapshot: BiometricSnapshot
    
    // Metadata
    var isSynced: Bool
    let createdAt: Date
    
    init(
        promptId: UUID,
        promptText: String,
        audioFileURL: URL,
        audioDuration: TimeInterval,
        locationSnapshot: LocationSnapshot,
        biometricSnapshot: BiometricSnapshot
    ) {
        self.id = UUID()
        self.promptId = promptId
        self.promptText = promptText
        self.audioFileURL = audioFileURL
        self.audioDuration = audioDuration
        self.locationSnapshot = locationSnapshot
        self.biometricSnapshot = biometricSnapshot
        self.timestamp = Date()
        self.isSynced = false
        self.createdAt = Date()
    }
}
