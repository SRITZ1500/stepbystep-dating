# Implementation Plan: StepByStep Dating

## Overview

This implementation plan transforms an existing watchOS workout tracking app into StepByStep Dating - a social connection platform that captures "telemetry heartbeats" through a 4-screen recording flow. The app simultaneously captures audio, location, and biometric data while users respond to specific prompts, creating rich multi-dimensional profiles.

The implementation reuses existing HealthKit integration from WorkoutManager while adding audio capture, location tracking, and a new Beehiiv-inspired UI with Flyers/Amazon Orange (#FF9900) color scheme.

## Tasks

- [-] 1. Set up core data models and configuration
  - Create TelemetryHeartbeat, LocationSnapshot, and BiometricSnapshot models with Codable conformance
  - Create AppConfiguration with 4 prompts and design constants
  - Define PromptScreen model for navigation
  - _Requirements: 6.1, 6.2, 6.3, 6.4, 10.1, 10.2, 10.3_

- [x] 1.1 Write property tests for data models
  - **Property 14: Heartbeat Completeness** - Validates that all required fields are present
  - **Property 15: Duration Validation** - Validates audio duration is 0-300 seconds
  - **Property 18: Timestamp Validity** - Validates timestamp is not in future
  - **Property 21: Prompt Identifier Validity** - Validates promptId matches configured prompts
  - **Validates: Requirements 6.1, 6.2, 6.3, 6.4, 6.6, 13.1, 13.6_

- [ ] 2. Implement BiometricService (transform existing WorkoutManager)
  - [x] 2.1 Refactor WorkoutManager into BiometricService
    - Rename class and update method names (startWorkout → startMonitoring, stopWorkout → stopMonitoring)
    - Keep HealthKit authorization, HKWorkoutSession, and HKLiveWorkoutBuilder setup
    - Keep heart rate and HRV monitoring logic
    - Remove WCSession, Mac connectivity, and emotion classification code
    - _Requirements: 4.1, 4.2, 16.1, 16.2, 16.3, 16.4, 16.5_
  
  - [x] 2.2 Add BiometricSnapshot aggregation
    - Implement stopMonitoring() to return BiometricSnapshot with aggregated statistics
    - Calculate average, min, max heart rate from readings
    - Include HRV data when available
    - _Requirements: 4.3, 4.4, 4.5_
  
  - [x] 2.3 Write property tests for BiometricService
    - **Property 4: Biometric Range Invariant** - Validates min ≤ avg ≤ max and 30-220 BPM range
    - **Property 19: Biometric Snapshot Validity** - Validates at least one reading exists
    - **Validates: Requirements 4.6, 4.7, 13.3**

- [ ] 3. Implement AudioCaptureService
  - [x] 3.1 Create AudioCaptureService with AVAudioRecorder
    - Request microphone permissions with rationale
    - Configure audio session for watchOS
    - Implement startCapture() to record audio to temporary file
    - Use AAC codec at 64kbps compression
    - _Requirements: 2.1, 2.2, 2.6, 8.1, 8.2, 15.1_
  
  - [x] 3.2 Add recording duration validation
    - Implement stopCapture() to return audio file URL
    - Validate recording is at least 3 seconds
    - Enforce maximum 300 second duration with auto-stop
    - _Requirements: 2.3, 2.4, 2.5_
  
  - [x] 3.3 Write property tests for AudioCaptureService
    - **Property 10: Audio Format Consistency** - Validates AAC codec at 64kbps
    - **Validates: Requirements 2.2, 15.1**

- [ ] 4. Implement LocationService
  - [x] 4.1 Create LocationService with CLLocationManager
    - Request location permissions (When In Use only)
    - Configure location manager with best accuracy
    - Implement startTracking() to collect location updates
    - Limit updates to maximum 1 point per second
    - _Requirements: 3.1, 3.2, 3.7, 8.1, 8.2, 14.3_
  
  - [x] 4.2 Add LocationSnapshot creation with calculations
    - Implement stopTracking() to return location history
    - Create LocationSnapshot with distance and speed calculations
    - Validate coordinates are within valid ranges
    - Limit location history to 300 points maximum
    - _Requirements: 3.3, 3.4, 3.5, 3.6, 15.6_
  
  - [x] 4.3 Write property tests for LocationService
    - **Property 3: Location Coordinate Validity** - Validates lat/long ranges
    - **Property 11: Location Rate Limiting** - Validates max 1 point per second
    - **Property 16: Distance Non-Negativity** - Validates distance ≥ 0
    - **Property 17: Speed Non-Negativity** - Validates speed ≥ 0
    - **Property 20: Location Snapshot Validity** - Validates at least one coordinate
    - **Property 25: Location History Size Limit** - Validates max 300 points
    - **Validates: Requirements 3.2, 3.4, 3.5, 3.6, 13.2, 13.4, 13.5, 14.3, 15.6**

- [x] 5. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [ ] 6. Implement RecordingManager orchestration
  - [x] 6.1 Create RecordingManager with service coordination
    - Initialize with AudioCaptureService, LocationService, and BiometricService
    - Implement startRecording() to start all three services concurrently using async/await
    - Implement stopRecording() to stop all services concurrently
    - Prevent concurrent recordings with state guard
    - _Requirements: 5.1, 5.2, 5.5, 17.1, 17.2_
  
  - [x] 6.2 Add real-time monitoring and feedback
    - Publish current heart rate at 1Hz frequency
    - Update recording duration timer at 0.1 second intervals
    - Handle service failures by canceling all services and discarding partial data
    - _Requirements: 5.3, 5.6, 18.1, 18.2, 18.3, 18.4_
  
  - [x] 6.3 Implement TelemetryHeartbeat creation
    - Aggregate data from all three services into TelemetryHeartbeat
    - Validate audio duration matches biometric duration within 1 second tolerance
    - Set unique ID, timestamp, and initialize sync status to false
    - _Requirements: 5.4, 6.1, 6.2, 6.3, 6.4_
  
  - [x] 6.4 Write property tests for RecordingManager
    - **Property 1: Recording Atomicity** - Validates all-or-nothing data capture
    - **Property 2: Data Consistency** - Validates audio/biometric duration match
    - **Property 6: Recording State Exclusivity** - Validates no concurrent recordings
    - **Property 9: Service Coordination** - Validates concurrent start/stop
    - **Validates: Requirements 5.1, 5.2, 5.3, 5.4, 5.5, 12.6, 17.1, 17.2, 17.3**

- [x] 7. Implement StorageManager for data persistence
  - [x] 7.1 Create StorageManager with file system operations
    - Implement save() to persist TelemetryHeartbeat to local storage
    - Copy audio file to permanent location: documents/heartbeats/{heartbeatId}/audio.m4a
    - Apply complete file protection for encryption at rest
    - Replace existing heartbeat when saving with same promptId
    - _Requirements: 7.1, 7.2, 7.3, 7.7, 20.1, 20.2, 20.4, 26_
  
  - [x] 7.2 Add retrieval and deletion methods
    - Implement fetch(promptId:) to retrieve heartbeat for specific prompt
    - Implement fetchAll() to return all saved heartbeats
    - Implement delete() to remove heartbeat data and audio file
    - Validate audio file exists and is readable before operations
    - _Requirements: 7.4, 7.5, 7.6, 15.4, 20.3, 20.5_
  
  - [x] 7.3 Add storage quota management
    - Track total storage usage for all heartbeats
    - Enforce 100MB maximum storage limit
    - Display storage usage information
    - Warn user when approaching limit
    - _Requirements: 15.2, 15.3, 15.5_
  
  - [x] 7.4 Write property tests for StorageManager
    - **Property 5: Prompt Uniqueness** - Validates one heartbeat per promptId
    - **Property 8: File Persistence** - Validates audio file exists at correct path
    - **Property 12: Storage Round-Trip** - Validates save/fetch preserves data
    - **Property 13: Deletion Completeness** - Validates complete removal
    - **Property 24: Storage Quota Enforcement** - Validates 100MB limit
    - **Property 26: File Protection Attributes** - Validates encryption at rest
    - **Property 27: Source File Validation** - Validates source file exists
    - **Validates: Requirements 6.5, 7.1, 7.2, 7.3, 7.4, 7.6, 15.2, 15.4, 20.1, 20.2, 20.3, 20.5**

- [x] 8. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 9. Implement NavigationController for 4-screen flow
  - Create NavigationController with 4 PromptScreen instances
  - Implement navigateToNext() and navigateToPrevious() with guards
  - Add horizontal slide animation (0.3s ease-in-out)
  - Track completion status for each prompt
  - Preserve recording state when navigating between screens
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 11.1, 11.2, 11.3, 11.4, 19.1, 19.2_

- [x] 9.1 Write property tests for NavigationController
  - **Property 22: Navigation State Preservation** - Validates state preservation across navigation
  - **Property 23: Completion Status Persistence** - Validates completion status after re-recording
  - **Validates: Requirements 11.3, 19.5**

- [x] 10. Implement PromptScreenView with Beehiiv-inspired UI
  - [x] 10.1 Create base screen layout
    - Display prompt text in System Rounded, Bold, 24pt, white
    - Use pure black background (#000000)
    - Add page indicators at bottom (4 dots, orange for active)
    - Show orange checkmark for completed prompts
    - _Requirements: 1.1, 10.2, 10.3, 10.5, 10.6, 19.2_
  
  - [x] 10.2 Implement recording button with animations
    - Create 80pt orange circular button with microphone icon
    - Change to stop icon when recording
    - Add pulsing animation (scale 1.0 → 1.1, 0.8s ease-in-out repeat)
    - _Requirements: 9.1, 9.2, 9.3, 10.1, 10.4_
  
  - [x] 10.3 Add real-time recording feedback
    - Display current heart rate in 48pt orange text above button
    - Show "---" placeholder when heart rate unavailable
    - Display duration timer in MM:SS format below button using System Monospaced font
    - Update heart rate at 1Hz without animation
    - _Requirements: 9.4, 9.5, 9.7, 10.7, 18.2, 18.3, 18.5_

- [x] 11. Implement permission management flow
  - [x] 11.1 Create permission request screen
    - Display rationale for microphone, location, and HealthKit permissions
    - Request all three permissions on first launch
    - Show "Open Settings" button with deep link when permissions denied
    - _Requirements: 8.1, 8.2, 8.6_
  
  - [x] 11.2 Add permission status monitoring
    - Check permission status on app foreground
    - Disable recording functionality when any permission denied
    - Enable recording when all permissions granted
    - _Requirements: 8.3, 8.4, 8.5_
  
  - [x] 11.3 Write property tests for permission handling
    - **Property 7: Permission Prerequisites** - Validates recording fails without permissions
    - **Validates: Requirements 2.6, 3.7, 4.8, 8.3**

- [x] 12. Implement error handling and recovery
  - [x] 12.1 Add recording validation errors
    - Handle recording too short error (< 3 seconds)
    - Handle recording too long with auto-stop at 300 seconds
    - Display appropriate error messages with retry options
    - _Requirements: 2.4, 2.5, 12.2_
  
  - [x] 12.2 Add service failure handling
    - Handle insufficient storage error with retry/discard options
    - Handle microphone hardware failure with audio session reset
    - Handle no heart rate data with warning but allow continuation
    - Handle location services disabled with deep link to settings
    - Discard partial data when any service fails during stop
    - _Requirements: 12.1, 12.3, 12.4, 12.5, 12.6_

- [x] 13. Implement completion tracking and profile view
  - Track which prompts have been completed
  - Calculate profile completion percentage (completedPrompts / 4 * 100)
  - Allow re-recording of any prompt (replaces previous recording)
  - Maintain completion status when re-recording
  - Display completion view when all 4 prompts are recorded
  - _Requirements: 1.6, 19.1, 19.2, 19.3, 19.4, 19.5_

- [x] 14. Add navigation gestures and transitions
  - Implement swipe left to navigate to next screen (except Screen 4)
  - Implement swipe right to navigate to previous screen (except Screen 1)
  - Show completion view when swiping left on Screen 4
  - Animate all transitions with 0.3s horizontal slide
  - _Requirements: 1.4, 11.1, 11.2, 11.5_

- [x] 15. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 16. Implement performance optimizations
  - Stop all services immediately when recording stops
  - Disable background location updates
  - Stream audio directly to file without memory buffering
  - Update heart rate display at 1Hz instead of every HealthKit update
  - Cancel active recording when navigating away from screen
  - _Requirements: 14.1, 14.2, 14.3, 14.4, 14.5, 14.6_

- [x] 17. Wire all components together in app entry point
  - [x] 17.1 Update app name and configuration
    - Rename from "PerformanceLedger" to "StepByStep Dating"
    - Update Info.plist with permission usage descriptions
    - Configure app icon and display name
    - _Requirements: 16.6_
  
  - [x] 17.2 Initialize and inject dependencies
    - Create instances of all services (Audio, Location, Biometric)
    - Create RecordingManager with service dependencies
    - Create StorageManager
    - Create NavigationController with 4 prompts
    - Wire everything together in main app view
    - _Requirements: All requirements - integration_

- [x] 17.3 Write integration tests
  - Test complete recording flow from start to save
  - Test permission flow with various combinations
  - Test navigation through all 4 screens
  - Test multi-recording session (all 4 prompts)
  - Test error recovery scenarios

- [x] 18. Final checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP
- Each task references specific requirements for traceability
- The implementation reuses existing HealthKit integration from WorkoutManager
- All audio files are encrypted at rest using iOS Data Protection API
- Property tests validate universal correctness properties from the design document
- Unit tests validate specific examples and edge cases
- Checkpoints ensure incremental validation throughout implementation
