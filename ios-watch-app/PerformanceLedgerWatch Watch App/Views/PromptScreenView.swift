//
//  PromptScreenView.swift
//  StepByStep Dating
//
//  Base screen layout for displaying prompts with Beehiiv-inspired design
//

import SwiftUI

struct PromptScreenView: View {
    let prompt: PromptScreen
    let currentScreenIndex: Int
    let totalScreens: Int
    @StateObject var recordingManager: RecordingManager
    let storageManager: StorageManager
    let onRecordingCompleted: (TelemetryHeartbeat, Int) -> Void
    let onSwipeLeftOnLastScreen: (() -> Void)?
    @State private var isRecording = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    @State private var errorType: RecordingErrorType = .generic
    @State private var showNoHeartRateWarning = false
    @EnvironmentObject var permissionViewModel: PermissionRequestViewModel
    
    init(prompt: PromptScreen,
         currentScreenIndex: Int,
         totalScreens: Int,
         recordingManager: RecordingManager,
         storageManager: StorageManager,
         onRecordingCompleted: @escaping (TelemetryHeartbeat, Int) -> Void,
         onSwipeLeftOnLastScreen: (() -> Void)? = nil) {
        self.prompt = prompt
        self.currentScreenIndex = currentScreenIndex
        self.totalScreens = totalScreens
        self._recordingManager = StateObject(wrappedValue: recordingManager)
        self.storageManager = storageManager
        self.onRecordingCompleted = onRecordingCompleted
        self.onSwipeLeftOnLastScreen = onSwipeLeftOnLastScreen
    }
    
    // Error types for different handling
    enum RecordingErrorType {
        case generic
        case insufficientStorage
        case microphoneHardware
        case locationServicesDisabled
    }
    
    var body: some View {
        ZStack {
            // Requirement 10.3: Pure black background (#000000) for OLED optimization
            Color.black
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top section with completion checkmark
                HStack {
                    Spacer()
                    
                    // Requirement 10.5: Show orange checkmark for completed prompts
                    if prompt.isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(AppConfiguration.primaryColor)
                            .padding(.trailing, 16)
                            .padding(.top, 8)
                    }
                }
                .frame(height: 40)
                
                Spacer()
                
                // Prompt text section
                // Requirement 10.2: Display prompt text in System Rounded, Bold, 24pt, white
                Text(prompt.promptText)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                
                Spacer()
                
                // Requirement 9.4, 18.2: Display current heart rate during recording
                if isRecording {
                    VStack(spacing: 4) {
                        // Requirement 9.4, 10.7: Display heart rate in 48pt orange text
                        // Requirement 9.7: Show "---" placeholder when heart rate unavailable
                        // Requirement 18.3: Update heart rate at 1Hz without animation
                        Text(recordingManager.currentHeartRate > 0 ? 
                             "\(Int(recordingManager.currentHeartRate))" : "---")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundColor(AppConfiguration.primaryColor)
                            .animation(nil, value: recordingManager.currentHeartRate) // No animation for updates
                        
                        Text("BPM")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    .transition(.scale.combined(with: .opacity))
                    .padding(.bottom, 8)
                }
                
                // Recording button section
                // Requirements 9.1, 9.2, 9.3, 10.1, 10.4: Recording button with animations
                // Requirement 8.3: Disable recording functionality when any permission denied
                Button(action: {
                    Task {
                        await handleRecordingButtonTap()
                    }
                }) {
                    ZStack {
                        // Requirement 10.4: 80pt diameter circle filled with orange color
                        Circle()
                            .fill(permissionViewModel.permissionStatus.allGranted ? 
                                  AppConfiguration.primaryColor : Color.gray)
                            .frame(width: 80, height: 80)
                            // Requirement 9.3: Pulsing animation (scale 1.0 → 1.1, 0.8s ease-in-out repeat)
                            .scaleEffect(isRecording ? 1.1 : 1.0)
                            .animation(
                                isRecording ? 
                                    .easeInOut(duration: 0.8).repeatForever(autoreverses: true) : 
                                    .easeInOut(duration: 0.3),
                                value: isRecording
                            )
                        
                        // Requirement 9.1, 9.2: Microphone icon when inactive, stop icon when recording
                        Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.white)
                            .opacity(permissionViewModel.permissionStatus.allGranted ? 1.0 : 0.5)
                    }
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(!permissionViewModel.permissionStatus.allGranted)
                
                // Requirement 9.5, 18.5: Display duration timer during recording
                if isRecording {
                    Text(formatDuration(recordingManager.recordingDuration))
                        .font(.system(size: 16, weight: .medium, design: .monospaced))
                        .foregroundColor(.gray)
                        .padding(.top, 8)
                }
                
                Spacer()
                
                // Page indicators at bottom
                // Requirement 10.5: Add page indicators at bottom (4 dots, orange for active)
                HStack(spacing: 8) {
                    ForEach(0..<totalScreens, id: \.self) { index in
                        Circle()
                            .fill(index == currentScreenIndex ? AppConfiguration.primaryColor : Color.gray)
                            .frame(width: index == currentScreenIndex ? 8 : 6,
                                   height: index == currentScreenIndex ? 8 : 6)
                    }
                }
                .padding(.bottom, 16)
            }
        }
        // Requirement 11.5: Detect swipe left on last screen to show completion view
        .gesture(
            currentScreenIndex == totalScreens - 1 ?
                DragGesture(minimumDistance: 30)
                    .onEnded { value in
                        // Detect swipe left (negative translation)
                        if value.translation.width < -30 {
                            onSwipeLeftOnLastScreen?()
                        }
                    } : nil
        )
        .onChange(of: recordingManager.isRecording) { newValue in
            // Sync local state with recording manager
            isRecording = newValue
        }
        .onChange(of: recordingManager.autoStoppedRecording) { autoStopped in
            // Requirement 2.5: Handle recording too long with auto-stop at 300 seconds
            if autoStopped {
                errorMessage = "Recording automatically stopped at 5 minutes maximum"
                errorType = .generic
                showErrorAlert = true
                // Reset the flag
                recordingManager.autoStoppedRecording = false
            }
        }
        .onChange(of: recordingManager.noHeartRateWarning) { hasWarning in
            // Requirement 12.4: Handle no heart rate data with warning but allow continuation
            if hasWarning {
                showNoHeartRateWarning = true
                // Reset the flag after showing warning
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    recordingManager.noHeartRateWarning = false
                }
            }
        }
        .alert("Recording Error", isPresented: $showErrorAlert) {
            switch errorType {
            case .insufficientStorage:
                // Requirement 12.1: Handle insufficient storage with retry/discard options
                Button("Retry", role: .none) {
                    Task {
                        await handleRecordingButtonTap()
                    }
                }
                Button("Discard", role: .destructive) {
                    // User chose to discard the recording
                }
            case .microphoneHardware:
                // Requirement 12.3: Handle microphone hardware failure with audio session reset
                Button("Try Again", role: .none) {
                    Task {
                        await recordingManager.resetAudioSession()
                        await handleRecordingButtonTap()
                    }
                }
                Button("Cancel", role: .cancel) {}
            case .locationServicesDisabled:
                // Requirement 12.5: Handle location services disabled with deep link to settings
                Button("Open Settings", role: .none) {
                    if let url = URL(string: "App-Prefs:Privacy&path=LOCATION") {
                        // Note: Deep linking to specific settings may not work on watchOS
                        // This will open the Settings app
                        #if os(iOS)
                        UIApplication.shared.open(url)
                        #endif
                    }
                }
                Button("Cancel", role: .cancel) {}
            case .generic:
                Button("Try Again", role: .cancel) {
                    // User can immediately retry recording
                }
            }
        } message: {
            Text(errorMessage)
        }
        .alert("No Heart Rate Detected", isPresented: $showNoHeartRateWarning) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Ensure watch is worn snugly. Recording was saved but may have incomplete biometric data.")
        }
        // Requirement 14.6: Cancel active recording when navigating away from screen
        .onDisappear {
            if recordingManager.isRecording {
                recordingManager.cancelRecording()
            }
        }
    }
    
    // MARK: - Private Methods
    
    /// Format duration in MM:SS format
    /// Requirement 9.5: Display duration timer in MM:SS format using System Monospaced font
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    /// Handle recording button tap - start or stop recording
    /// Requirements 2.4, 2.5, 12.1, 12.2, 12.3, 12.4, 12.5, 12.6: Handle all error scenarios
    /// Requirements 19.1, 19.4, 19.5: Track completion and allow re-recording
    private func handleRecordingButtonTap() async {
        if isRecording {
            // Stop recording
            do {
                let heartbeat = try await recordingManager.stopRecording()
                
                // Requirement 19.1: Save heartbeat to storage
                try await storageManager.save(heartbeat)
                
                // Requirement 19.1, 19.5: Mark prompt as completed and maintain status on re-recording
                onRecordingCompleted(heartbeat, currentScreenIndex)
                
                print("Recording completed and saved: \(heartbeat.id)")
            } catch RecordingError.recordingTooShort {
                // Requirement 12.2: Display error message for recording too short
                errorMessage = "Recording must be at least 3 seconds"
                errorType = .generic
                showErrorAlert = true
            } catch RecordingError.insufficientStorage {
                // Requirement 12.1: Handle insufficient storage error
                errorMessage = "Not enough storage space. Please free up space and try again."
                errorType = .insufficientStorage
                showErrorAlert = true
            } catch RecordingError.microphoneHardwareFailure {
                // Requirement 12.3: Handle microphone hardware failure
                errorMessage = "Microphone hardware failure. Please try again."
                errorType = .microphoneHardware
                showErrorAlert = true
            } catch RecordingError.serviceStopFailed {
                // Requirement 12.6: Handle service failures during stop
                errorMessage = "Failed to complete recording. All data has been discarded."
                errorType = .generic
                showErrorAlert = true
            } catch {
                // Handle other errors
                errorMessage = "Failed to stop recording: \(error.localizedDescription)"
                errorType = .generic
                showErrorAlert = true
            }
        } else {
            // Start recording
            do {
                try await recordingManager.startRecording(for: prompt.id)
            } catch RecordingError.locationServicesDisabled {
                // Requirement 12.5: Handle location services disabled
                errorMessage = "Location Services are disabled. Enable in Settings > Privacy > Location Services"
                errorType = .locationServicesDisabled
                showErrorAlert = true
            } catch RecordingError.microphoneHardwareFailure {
                // Requirement 12.3: Handle microphone hardware failure
                errorMessage = "Microphone hardware failure. Please try again."
                errorType = .microphoneHardware
                showErrorAlert = true
            } catch {
                errorMessage = "Failed to start recording: \(error.localizedDescription)"
                errorType = .generic
                showErrorAlert = true
            }
        }
    }
}

// MARK: - Preview

#Preview {
    let promptConfig = PromptConfiguration(number: 1, text: "TELL ME HOW YOU GO")
    let prompt = PromptScreen(promptConfig: promptConfig)
    
    let audioService = AudioCaptureService()
    let locationService = LocationService()
    let biometricService = BiometricService()
    let recordingManager = RecordingManager(
        audioService: audioService,
        locationService: locationService,
        biometricService: biometricService
    )
    let storageManager = StorageManager()
    
    return PromptScreenView(
        prompt: prompt,
        currentScreenIndex: 0,
        totalScreens: 4,
        recordingManager: recordingManager,
        storageManager: storageManager,
        onRecordingCompleted: { _, _ in },
        onSwipeLeftOnLastScreen: nil
    )
}
