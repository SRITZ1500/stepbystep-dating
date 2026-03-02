import Foundation
import AVFoundation

enum AudioCaptureError: Error {
    case permissionDenied
    case recordingFailed
    case notRecording
    case audioSessionSetupFailed
    case recordingTooShort
}

protocol AudioCaptureServiceProtocol {
    var isCapturing: Bool { get }
    var audioLevel: Float { get }
    
    func startCapture() throws
    func stopCapture() throws -> URL
    func requestMicrophonePermission() async -> Bool
}

class AudioCaptureService: NSObject, ObservableObject, AudioCaptureServiceProtocol {
    @Published var isCapturing: Bool = false
    @Published var audioLevel: Float = 0.0
    
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var recordingStartTime: Date?
    private var autoStopTimer: Timer?
    
    // Constants for duration validation
    private let minRecordingDuration: TimeInterval = 3.0 // 3 seconds
    private let maxRecordingDuration: TimeInterval = 300.0 // 5 minutes
    
    override init() {
        super.init()
    }
    
    deinit {
        autoStopTimer?.invalidate()
    }
    
    /// Request microphone permission from the user
    /// - Returns: true if permission granted, false otherwise
    func requestMicrophonePermission() async -> Bool {
        return await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }
    
    /// Start capturing audio to a temporary file
    /// - Throws: AudioCaptureError if permission denied or setup fails
    func startCapture() throws {
        // Check microphone permission
        let permissionStatus = AVAudioSession.sharedInstance().recordPermission
        guard permissionStatus == .granted else {
            throw AudioCaptureError.permissionDenied
        }
        
        // Configure audio session for watchOS
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .default)
            try audioSession.setActive(true)
        } catch {
            throw AudioCaptureError.audioSessionSetupFailed
        }
        
        // Create temporary file URL for recording
        let tempDirectory = FileManager.default.temporaryDirectory
        let fileName = "recording_\(UUID().uuidString).m4a"
        recordingURL = tempDirectory.appendingPathComponent(fileName)
        
        guard let url = recordingURL else {
            throw AudioCaptureError.recordingFailed
        }
        
        // Configure audio recorder settings with AAC codec at 64kbps
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
            AVEncoderBitRateKey: 64000 // 64kbps compression
        ]
        
        // Create and start audio recorder
        do {
            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.prepareToRecord()
            
            guard audioRecorder?.record() == true else {
                throw AudioCaptureError.recordingFailed
            }
            
            // Track recording start time
            recordingStartTime = Date()
            isCapturing = true
            
            // Set up auto-stop timer for maximum duration
            setupAutoStopTimer()
        } catch {
            throw AudioCaptureError.recordingFailed
        }
    }
    
    /// Stop capturing audio and return the file URL
    /// - Returns: URL of the recorded audio file
    /// - Throws: AudioCaptureError if not currently recording or recording too short
    func stopCapture() throws -> URL {
        guard isCapturing, let recorder = audioRecorder else {
            throw AudioCaptureError.notRecording
        }
        
        // Validate recording duration
        guard let startTime = recordingStartTime else {
            throw AudioCaptureError.recordingFailed
        }
        
        let duration = Date().timeIntervalSince(startTime)
        guard duration >= minRecordingDuration else {
            // Stop recording and clean up
            recorder.stop()
            isCapturing = false
            autoStopTimer?.invalidate()
            autoStopTimer = nil
            try? AVAudioSession.sharedInstance().setActive(false)
            
            // Delete the invalid recording file
            if let url = recordingURL {
                try? FileManager.default.removeItem(at: url)
            }
            
            throw AudioCaptureError.recordingTooShort
        }
        
        recorder.stop()
        isCapturing = false
        
        // Clean up timer
        autoStopTimer?.invalidate()
        autoStopTimer = nil
        
        // Deactivate audio session
        try? AVAudioSession.sharedInstance().setActive(false)
        
        guard let url = recordingURL else {
            throw AudioCaptureError.recordingFailed
        }
        
        // Verify file exists
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw AudioCaptureError.recordingFailed
        }
        
        return url
    }
    
    /// Set up timer to automatically stop recording at maximum duration
    private func setupAutoStopTimer() {
        autoStopTimer?.invalidate()
        autoStopTimer = Timer.scheduledTimer(withTimeInterval: maxRecordingDuration, repeats: false) { [weak self] _ in
            guard let self = self, self.isCapturing else { return }
            
            // Auto-stop the recording
            self.audioRecorder?.stop()
            self.isCapturing = false
            self.autoStopTimer = nil
            
            // Deactivate audio session
            try? AVAudioSession.sharedInstance().setActive(false)
        }
    }
}
