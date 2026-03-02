import Foundation
import Combine
import CoreLocation
import AVFoundation

/// Errors that can occur during recording operations
enum RecordingError: LocalizedError {
    case alreadyRecording
    case notRecording
    case recordingTooShort
    case invalidPromptId
    case audioCaptureFailed(Error)
    case locationTrackingFailed(Error)
    case biometricMonitoringFailed(Error)
    case serviceStartupFailed([Error])
    case durationMismatch(audioDuration: TimeInterval, biometricDuration: TimeInterval)
    case insufficientStorage
    case microphoneHardwareFailure
    case noHeartRateData
    case locationServicesDisabled
    case serviceStopFailed([Error])
    
    var errorDescription: String? {
        switch self {
        case .alreadyRecording:
            return "A recording is already in progress"
        case .notRecording:
            return "No recording is currently in progress"
        case .recordingTooShort:
            return "Recording must be at least 3 seconds"
        case .invalidPromptId:
            return "Invalid prompt identifier"
        case .audioCaptureFailed(let error):
            return "Audio capture failed: \(error.localizedDescription)"
        case .locationTrackingFailed(let error):
            return "Location tracking failed: \(error.localizedDescription)"
        case .biometricMonitoringFailed(let error):
            return "Biometric monitoring failed: \(error.localizedDescription)"
        case .serviceStartupFailed(let errors):
            return "Failed to start services: \(errors.map { $0.localizedDescription }.joined(separator: ", "))"
        case .durationMismatch(let audioDuration, let biometricDuration):
            return "Audio duration (\(audioDuration)s) does not match biometric duration (\(biometricDuration)s)"
        case .insufficientStorage:
            return "Not enough storage space"
        case .microphoneHardwareFailure:
            return "Microphone hardware failure. Please try again."
        case .noHeartRateData:
            return "No heart rate detected. Ensure watch is worn snugly"
        case .locationServicesDisabled:
            return "Location Services are disabled"
        case .serviceStopFailed(let errors):
            return "Failed to stop services: \(errors.map { $0.localizedDescription }.joined(separator: ", "))"
        }
    }
}

/// Protocol defining the recording manager interface
protocol RecordingManagerProtocol {
    var isRecording: Bool { get }
    var currentHeartRate: Double { get }
    var recordingDuration: TimeInterval { get }
    
    func startRecording(for promptId: UUID) async throws
    func stopRecording() async throws -> TelemetryHeartbeat
    func cancelRecording()
}

/// Orchestrates the simultaneous capture of audio, location, and biometric data
class RecordingManager: NSObject, ObservableObject, RecordingManagerProtocol {
    // MARK: - Published Properties
    
    @Published var isRecording: Bool = false
    @Published var currentHeartRate: Double = 0
    @Published var recordingDuration: TimeInterval = 0
    @Published var autoStoppedRecording: Bool = false
    @Published var noHeartRateWarning: Bool = false
    
    // MARK: - Private Properties
    
    private let audioService: AudioCaptureService
    private let locationService: LocationService
    private let biometricService: BiometricService
    
    private var recordingStartTime: Date?
    private var currentPromptId: UUID?
    private var durationTimer: Timer?
    private var cancellables = Set<AnyCancellable>()
    
    // Constants
    private let minRecordingDuration: TimeInterval = 3.0
    
    // MARK: - Initialization
    
    init(audioService: AudioCaptureService,
         locationService: LocationService,
         biometricService: BiometricService) {
        self.audioService = audioService
        self.locationService = locationService
        self.biometricService = biometricService
        
        super.init()
        
        // Subscribe to biometric service heart rate updates
        biometricService.$currentHeartRate
            .receive(on: DispatchQueue.main)
            .assign(to: &$currentHeartRate)
        
        // Monitor audio service for auto-stop at max duration
        // Requirement 2.5: Handle recording too long with auto-stop at 300 seconds
        audioService.$isCapturing
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isCapturing in
                guard let self = self else { return }
                
                // If audio stops capturing while we think we're recording, it's an auto-stop
                if self.isRecording && !isCapturing {
                    Task {
                        await self.handleAutoStop()
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    deinit {
        durationTimer?.invalidate()
    }
    
    // MARK: - Public Methods
    
    /// Start recording audio, location, and biometric data concurrently
    /// - Parameter promptId: The UUID of the prompt being recorded
    /// - Throws: RecordingError if already recording or if any service fails to start
    func startRecording(for promptId: UUID) async throws {
        // Requirement 5.5: Prevent concurrent recordings with state guard
        guard !isRecording else {
            throw RecordingError.alreadyRecording
        }
        
        // Requirement 12.5: Check if location services are enabled at system level
        if !CLLocationManager.locationServicesEnabled() {
            throw RecordingError.locationServicesDisabled
        }
        
        // Initialize recording state
        isRecording = true
        recordingStartTime = Date()
        currentPromptId = promptId
        recordingDuration = 0
        noHeartRateWarning = false
        
        // Requirement 5.1, 17.1: Start all three services concurrently using async/await
        do {
            try await withThrowingTaskGroup(of: Void.self) { group in
                // Start audio capture
                group.addTask {
                    try self.audioService.startCapture()
                }
                
                // Start location tracking
                group.addTask {
                    self.locationService.startTracking()
                }
                
                // Start biometric monitoring
                group.addTask {
                    try self.biometricService.startMonitoring()
                }
                
                // Wait for all services to start successfully
                // If any service fails, all tasks are automatically cancelled
                try await group.waitForAll()
            }
            
            // All services started successfully, start duration timer
            startDurationTimer()
            
        } catch {
            // Requirement 17.3: If any service fails during start, cancel all services
            await cancelAllServices()
            
            // Reset recording state
            isRecording = false
            recordingStartTime = nil
            currentPromptId = nil
            
            // Wrap the error appropriately
            if let audioError = error as? AudioCaptureError {
                // Requirement 12.3: Handle microphone hardware failure
                if audioError == .audioSessionSetupFailed || audioError == .recordingFailed {
                    throw RecordingError.microphoneHardwareFailure
                }
                throw RecordingError.audioCaptureFailed(audioError)
            } else if let biometricError = error as? BiometricError {
                throw RecordingError.biometricMonitoringFailed(biometricError)
            } else {
                throw RecordingError.serviceStartupFailed([error])
            }
        }
    }
    
    /// Stop recording all services concurrently and return TelemetryHeartbeat
    /// - Returns: TelemetryHeartbeat with all aggregated data
    /// - Throws: RecordingError if not currently recording, recording is too short, or validation fails
    func stopRecording() async throws -> TelemetryHeartbeat {
        guard isRecording else {
            throw RecordingError.notRecording
        }
        
        // Validate recording duration
        guard let startTime = recordingStartTime else {
            throw RecordingError.notRecording
        }
        
        let duration = Date().timeIntervalSince(startTime)
        guard duration >= minRecordingDuration else {
            // Cancel all services and discard partial data
            await cancelAllServices()
            isRecording = false
            stopDurationTimer()
            throw RecordingError.recordingTooShort
        }
        
        // Get current prompt ID
        guard let promptId = currentPromptId else {
            throw RecordingError.invalidPromptId
        }
        
        // Requirement 5.2, 17.2: Stop all three services concurrently
        // Requirement 12.6: Discard partial data when any service fails during stop
        let (audioURL, locations, biometrics) = try await withThrowingTaskGroup(
            of: RecordingResult.self
        ) { group in
            // Stop audio capture
            group.addTask {
                do {
                    let url = try self.audioService.stopCapture()
                    return .audio(url)
                } catch {
                    // Requirement 12.3: Handle microphone hardware failure
                    if let audioError = error as? AudioCaptureError,
                       audioError == .audioSessionSetupFailed || audioError == .recordingFailed {
                        throw RecordingError.microphoneHardwareFailure
                    }
                    throw RecordingError.audioCaptureFailed(error)
                }
            }
            
            // Stop location tracking
            group.addTask {
                let locations = self.locationService.stopTracking()
                return .location(locations)
            }
            
            // Stop biometric monitoring
            group.addTask {
                let snapshot = self.biometricService.stopMonitoring()
                return .biometric(snapshot)
            }
            
            // Collect results from all services
            var audioURL: URL?
            var locations: [CLLocation] = []
            var biometrics: BiometricSnapshot?
            var stopErrors: [Error] = []
            
            do {
                for try await result in group {
                    switch result {
                    case .audio(let url):
                        audioURL = url
                    case .location(let locs):
                        locations = locs
                    case .biometric(let snapshot):
                        biometrics = snapshot
                    }
                }
            } catch {
                // Requirement 12.6: If any service fails during stop, discard all partial data
                stopErrors.append(error)
                
                // Cancel remaining tasks
                group.cancelAll()
                
                // Clean up any partial data
                await cancelAllServices()
                
                // Reset recording state
                isRecording = false
                stopDurationTimer()
                recordingStartTime = nil
                currentPromptId = nil
                
                throw error
            }
            
            // Ensure all results are present
            guard let finalAudioURL = audioURL,
                  let finalBiometrics = biometrics else {
                // Requirement 12.6: Discard partial data if any service failed
                await cancelAllServices()
                isRecording = false
                stopDurationTimer()
                recordingStartTime = nil
                currentPromptId = nil
                throw RecordingError.serviceStopFailed(stopErrors)
            }
            
            return (finalAudioURL, locations, finalBiometrics)
        }
        
        // Step 2: Create LocationSnapshot from locations array
        let locationSnapshot = LocationSnapshot(locations: locations)
        
        // Step 3: Get prompt text from AppConfiguration using currentPromptId
        guard let prompt = AppConfiguration.prompts.first(where: { $0.id == promptId }) else {
            throw RecordingError.invalidPromptId
        }
        
        // Step 4: Calculate audio duration (use actual recording duration)
        let audioDuration = duration
        
        // Step 5: Validate audio duration matches biometric duration within 1 second tolerance
        // Requirement 5.4: Audio duration must match biometric recording duration within 1 second
        let biometricDuration = biometrics.recordingDuration
        let durationDifference = abs(audioDuration - biometricDuration)
        guard durationDifference <= 1.0 else {
            throw RecordingError.durationMismatch(
                audioDuration: audioDuration,
                biometricDuration: biometricDuration
            )
        }
        
        // Requirement 12.4: Check for no heart rate data - warn but allow continuation
        if biometrics.readings.isEmpty || biometrics.averageHeartRate == 0 {
            // Set warning flag but continue with recording
            DispatchQueue.main.async {
                self.noHeartRateWarning = true
            }
        }
        
        // Step 6: Create TelemetryHeartbeat with all aggregated data
        // Requirements 6.1, 6.2, 6.3, 6.4: Create heartbeat with unique ID, timestamp, and sync status
        let heartbeat = TelemetryHeartbeat(
            promptId: promptId,
            promptText: prompt.text,
            audioFileURL: audioURL,
            audioDuration: audioDuration,
            locationSnapshot: locationSnapshot,
            biometricSnapshot: biometrics
        )
        
        // Reset recording state
        isRecording = false
        stopDurationTimer()
        recordingStartTime = nil
        currentPromptId = nil
        
        return heartbeat
    }
    
    /// Cancel the current recording and discard all partial data
    func cancelRecording() {
        guard isRecording else { return }
        
        Task {
            await cancelAllServices()
        }
        
        // Reset recording state
        isRecording = false
        stopDurationTimer()
        recordingStartTime = nil
        currentPromptId = nil
    }
    
    /// Reset audio session after microphone hardware failure
    /// Requirement 12.3: Handle microphone hardware failure with audio session reset
    func resetAudioSession() async {
        // Deactivate and reactivate audio session
        try? AVAudioSession.sharedInstance().setActive(false)
        try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 second delay
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    
    // MARK: - Private Methods
    
    /// Handle auto-stop when recording reaches maximum duration
    /// Requirement 2.5: Handle recording too long with auto-stop at 300 seconds
    private func handleAutoStop() async {
        guard isRecording else { return }
        
        // Stop location and biometric services
        _ = locationService.stopTracking()
        _ = biometricService.stopMonitoring()
        
        // Reset recording state
        isRecording = false
        stopDurationTimer()
        recordingStartTime = nil
        currentPromptId = nil
        
        // Notify UI that recording was auto-stopped
        DispatchQueue.main.async {
            self.autoStoppedRecording = true
        }
    }
    
    /// Cancel all services and discard partial data
    private func cancelAllServices() async {
        // Stop audio capture (discard recording)
        if audioService.isCapturing {
            try? audioService.stopCapture()
        }
        
        // Stop location tracking
        if locationService.isTracking {
            _ = locationService.stopTracking()
        }
        
        // Stop biometric monitoring
        if biometricService.isMonitoring {
            _ = biometricService.stopMonitoring()
        }
    }
    
    /// Start the duration timer that updates at 0.1 second intervals
    /// Requirement 5.6: Update duration timer display at 0.1 second intervals
    private func startDurationTimer() {
        stopDurationTimer() // Clean up any existing timer
        
        durationTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self,
                  let startTime = self.recordingStartTime else { return }
            
            DispatchQueue.main.async {
                self.recordingDuration = Date().timeIntervalSince(startTime)
            }
        }
    }
    
    /// Stop the duration timer
    private func stopDurationTimer() {
        durationTimer?.invalidate()
        durationTimer = nil
        recordingDuration = 0
    }
}

// MARK: - Helper Types

/// Internal enum to handle different result types from concurrent operations
private enum RecordingResult {
    case audio(URL)
    case location([CLLocation])
    case biometric(BiometricSnapshot)
}
