//
//  AudioCaptureServicePropertyTests.swift
//  StepByStep Dating
//
//  Property-based tests for AudioCaptureService
//

import XCTest
import AVFoundation
@testable import PerformanceLedgerWatch_Watch_App

/// Property-based tests for AudioCaptureService validation and correctness
final class AudioCaptureServicePropertyTests: XCTestCase {
    
    // MARK: - Test Configuration
    
    /// Number of random test cases to generate for each property test
    private let propertyTestIterations = 100
    
    var audioService: AudioCaptureService!
    
    override func setUp() {
        super.setUp()
        audioService = AudioCaptureService()
    }
    
    override func tearDown() {
        audioService = nil
        super.tearDown()
    }
    
    // MARK: - Property 10: Audio Format Consistency
    // **Validates: Requirements 2.2, 15.1**
    
    func testProperty10_AudioFormatConsistency_AACCodec() async throws {
        // Property: For any audio recording, the output file uses AAC codec at 64kbps compression
        
        // Request permission first
        let permissionGranted = await audioService.requestMicrophonePermission()
        guard permissionGranted else {
            throw XCTSkip("Microphone permission not granted - skipping test")
        }
        
        // Test multiple recordings to ensure consistency
        let testIterations = min(5, propertyTestIterations / 20) // Limit to 5 actual recordings
        
        for iteration in 0..<testIterations {
            // Start recording
            try audioService.startCapture()
            XCTAssertTrue(audioService.isCapturing, "Recording should be active")
            
            // Record for minimum duration plus random extra time (3-6 seconds)
            let recordingDuration = 3.0 + Double.random(in: 0...3.0)
            try await Task.sleep(nanoseconds: UInt64(recordingDuration * 1_000_000_000))
            
            // Stop recording and get URL
            let audioURL = try audioService.stopCapture()
            XCTAssertFalse(audioService.isCapturing, "Recording should be stopped")
            
            // Verify file exists
            XCTAssertTrue(
                FileManager.default.fileExists(atPath: audioURL.path),
                "Audio file must exist at returned URL"
            )
            
            // Verify audio format using AVAudioFile
            do {
                let audioFile = try AVAudioFile(forReading: audioURL)
                let format = audioFile.fileFormat
                
                // Verify AAC codec (MPEG4AAC format)
                let formatDescription = format.formatDescription
                let audioStreamBasicDescription = CMAudioFormatDescriptionGetStreamBasicDescription(formatDescription)
                
                if let asbd = audioStreamBasicDescription {
                    XCTAssertEqual(
                        asbd.pointee.mFormatID,
                        kAudioFormatMPEG4AAC,
                        "Iteration \(iteration): Audio format must be AAC (MPEG4AAC)"
                    )
                    
                    // Verify single channel (mono)
                    XCTAssertEqual(
                        asbd.pointee.mChannelsPerFrame,
                        1,
                        "Iteration \(iteration): Audio must be mono (1 channel)"
                    )
                    
                    // Verify sample rate is 44100 Hz
                    XCTAssertEqual(
                        asbd.pointee.mSampleRate,
                        44100.0,
                        accuracy: 0.1,
                        "Iteration \(iteration): Sample rate must be 44100 Hz"
                    )
                }
                
                // Verify bitrate is approximately 64kbps
                // Note: Actual bitrate may vary slightly due to VBR encoding
                let fileSize = try FileManager.default.attributesOfItem(atPath: audioURL.path)[.size] as? UInt64 ?? 0
                let duration = audioFile.length / Int64(format.sampleRate)
                
                if duration > 0 {
                    let actualBitrate = Double(fileSize * 8) / Double(duration) // bits per second
                    
                    // Allow 20% tolerance for VBR encoding (51.2kbps to 76.8kbps)
                    XCTAssertGreaterThanOrEqual(
                        actualBitrate,
                        51200.0,
                        "Iteration \(iteration): Bitrate should be at least 51.2kbps (80% of target)"
                    )
                    
                    XCTAssertLessThanOrEqual(
                        actualBitrate,
                        76800.0,
                        "Iteration \(iteration): Bitrate should be at most 76.8kbps (120% of target)"
                    )
                }
                
            } catch {
                XCTFail("Iteration \(iteration): Failed to read audio file format: \(error)")
            }
            
            // Clean up test file
            try? FileManager.default.removeItem(at: audioURL)
        }
    }
    
    func testProperty10_AudioFormatConsistency_FileExtension() async throws {
        // Property: Audio files always have .m4a extension (AAC container format)
        
        let permissionGranted = await audioService.requestMicrophonePermission()
        guard permissionGranted else {
            throw XCTSkip("Microphone permission not granted - skipping test")
        }
        
        // Test multiple recordings
        for _ in 0..<min(3, propertyTestIterations / 30) {
            try audioService.startCapture()
            
            // Record for minimum duration
            try await Task.sleep(nanoseconds: 3_500_000_000) // 3.5 seconds
            
            let audioURL = try audioService.stopCapture()
            
            // Verify .m4a extension
            XCTAssertEqual(
                audioURL.pathExtension.lowercased(),
                "m4a",
                "Audio file must have .m4a extension"
            )
            
            // Clean up
            try? FileManager.default.removeItem(at: audioURL)
        }
    }
    
    func testProperty10_AudioFormatConsistency_CompressionEfficiency() async throws {
        // Property: AAC compression at 64kbps produces files smaller than uncompressed audio
        
        let permissionGranted = await audioService.requestMicrophonePermission()
        guard permissionGranted else {
            throw XCTSkip("Microphone permission not granted - skipping test")
        }
        
        // Record a sample
        try audioService.startCapture()
        let recordingDuration = 5.0 // 5 seconds
        try await Task.sleep(nanoseconds: UInt64(recordingDuration * 1_000_000_000))
        let audioURL = try audioService.stopCapture()
        
        // Get compressed file size
        let fileSize = try FileManager.default.attributesOfItem(atPath: audioURL.path)[.size] as? UInt64 ?? 0
        
        // Calculate expected uncompressed size
        // 44100 Hz * 2 bytes per sample (16-bit) * 1 channel * duration
        let expectedUncompressedSize = UInt64(44100 * 2 * recordingDuration)
        
        // Compressed file should be significantly smaller (at least 50% smaller)
        XCTAssertLessThan(
            Double(fileSize),
            Double(expectedUncompressedSize) * 0.5,
            "Compressed AAC file should be at least 50% smaller than uncompressed audio"
        )
        
        // Clean up
        try? FileManager.default.removeItem(at: audioURL)
    }
    
    func testProperty10_AudioFormatConsistency_ReadableByAVFoundation() async throws {
        // Property: All generated audio files are readable by AVFoundation
        
        let permissionGranted = await audioService.requestMicrophonePermission()
        guard permissionGranted else {
            throw XCTSkip("Microphone permission not granted - skipping test")
        }
        
        // Test multiple recordings with varying durations
        let durations = [3.0, 5.0, 10.0] // seconds
        
        for duration in durations {
            try audioService.startCapture()
            try await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            let audioURL = try audioService.stopCapture()
            
            // Verify file is readable
            XCTAssertNoThrow(
                try AVAudioFile(forReading: audioURL),
                "Audio file with \(duration)s duration must be readable by AVAudioFile"
            )
            
            // Verify file can be opened by AVAudioPlayer
            XCTAssertNoThrow(
                try AVAudioPlayer(contentsOf: audioURL),
                "Audio file with \(duration)s duration must be playable by AVAudioPlayer"
            )
            
            // Clean up
            try? FileManager.default.removeItem(at: audioURL)
        }
    }
    
    // MARK: - Additional Format Validation Tests
    
    func testAudioFormat_ConsistentSettings() async throws {
        // Property: Audio settings remain consistent across multiple recordings
        
        let permissionGranted = await audioService.requestMicrophonePermission()
        guard permissionGranted else {
            throw XCTSkip("Microphone permission not granted - skipping test")
        }
        
        var formatIDs: [AudioFormatID] = []
        var sampleRates: [Double] = []
        var channelCounts: [UInt32] = []
        
        // Record multiple samples
        for _ in 0..<3 {
            try audioService.startCapture()
            try await Task.sleep(nanoseconds: 3_500_000_000)
            let audioURL = try audioService.stopCapture()
            
            // Extract format information
            let audioFile = try AVAudioFile(forReading: audioURL)
            let format = audioFile.fileFormat
            
            if let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(format.formatDescription)?.pointee {
                formatIDs.append(asbd.mFormatID)
                sampleRates.append(asbd.mSampleRate)
                channelCounts.append(asbd.mChannelsPerFrame)
            }
            
            // Clean up
            try? FileManager.default.removeItem(at: audioURL)
        }
        
        // Verify all recordings have identical format settings
        XCTAssertTrue(
            formatIDs.allSatisfy { $0 == formatIDs.first },
            "All recordings must use the same audio format"
        )
        
        XCTAssertTrue(
            sampleRates.allSatisfy { abs($0 - sampleRates.first!) < 0.1 },
            "All recordings must use the same sample rate"
        )
        
        XCTAssertTrue(
            channelCounts.allSatisfy { $0 == channelCounts.first },
            "All recordings must use the same channel count"
        )
    }
    
    func testAudioFormat_FileSizeScalesWithDuration() async throws {
        // Property: File size scales approximately linearly with recording duration
        
        let permissionGranted = await audioService.requestMicrophonePermission()
        guard permissionGranted else {
            throw XCTSkip("Microphone permission not granted - skipping test")
        }
        
        var fileSizes: [UInt64] = []
        var durations: [Double] = []
        
        // Record samples with different durations
        let testDurations = [3.0, 6.0, 9.0]
        
        for duration in testDurations {
            try audioService.startCapture()
            try await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            let audioURL = try audioService.stopCapture()
            
            let fileSize = try FileManager.default.attributesOfItem(atPath: audioURL.path)[.size] as? UInt64 ?? 0
            fileSizes.append(fileSize)
            durations.append(duration)
            
            // Clean up
            try? FileManager.default.removeItem(at: audioURL)
        }
        
        // Verify file size scales with duration (within 30% tolerance for overhead)
        for i in 1..<fileSizes.count {
            let sizeRatio = Double(fileSizes[i]) / Double(fileSizes[0])
            let durationRatio = durations[i] / durations[0]
            
            XCTAssertEqual(
                sizeRatio,
                durationRatio,
                accuracy: durationRatio * 0.3,
                "File size should scale approximately linearly with duration"
            )
        }
    }
    
    func testAudioFormat_ValidAudioData() async throws {
        // Property: Generated audio files contain valid audio data (non-zero samples)
        
        let permissionGranted = await audioService.requestMicrophonePermission()
        guard permissionGranted else {
            throw XCTSkip("Microphone permission not granted - skipping test")
        }
        
        try audioService.startCapture()
        try await Task.sleep(nanoseconds: 3_500_000_000)
        let audioURL = try audioService.stopCapture()
        
        // Read audio file
        let audioFile = try AVAudioFile(forReading: audioURL)
        
        // Verify file has non-zero length
        XCTAssertGreaterThan(
            audioFile.length,
            0,
            "Audio file must contain audio samples"
        )
        
        // Verify duration matches approximately the recording time
        let fileDuration = Double(audioFile.length) / audioFile.fileFormat.sampleRate
        XCTAssertGreaterThanOrEqual(
            fileDuration,
            3.0,
            "Audio file duration must be at least the minimum recording duration"
        )
        
        // Clean up
        try? FileManager.default.removeItem(at: audioURL)
    }
}
