# Service Failure Handling

## Overview

This document describes the comprehensive error handling implementation for service failures in the StepByStep Dating app. This covers hardware failures, system-level issues, and data quality problems that can occur during recording.

## Requirements

- **Requirement 12.1**: Handle insufficient storage error with retry/discard options
- **Requirement 12.3**: Handle microphone hardware failure with audio session reset
- **Requirement 12.4**: Handle no heart rate data with warning but allow continuation
- **Requirement 12.5**: Handle location services disabled with deep link to settings
- **Requirement 12.6**: Discard partial data when any service fails during stop

## Implementation

### 1. Insufficient Storage Error

**Location**: `RecordingManager.stopRecording()` and `StorageManager.save()`

When storage space is insufficient:
- The `StorageManager` checks available space before saving
- Throws `StorageError.storageQuotaExceeded` if quota would be exceeded
- `RecordingManager` wraps this as `RecordingError.insufficientStorage`

**UI Handling**: `PromptScreenView.handleRecordingButtonTap()`
- Catches `RecordingError.insufficientStorage`
- Displays alert: "Not enough storage space. Please free up space and try again."
- Provides two options:
  - **Retry**: Attempts to save the recording again after user frees space
  - **Discard**: Abandons the recording without saving

**User Experience**:
1. User completes recording
2. System detects insufficient storage
3. Alert appears with retry/discard options
4. If user chooses Retry, recording is attempted again
5. If user chooses Discard, recording data is discarded

### 2. Microphone Hardware Failure

**Location**: `RecordingManager.startRecording()` and `RecordingManager.stopRecording()`

When microphone hardware fails:
- The `AudioCaptureService` throws `AudioCaptureError.audioSessionSetupFailed` or `AudioCaptureError.recordingFailed`
- `RecordingManager` detects these specific errors and wraps them as `RecordingError.microphoneHardwareFailure`
- All services are cancelled and partial data is discarded

**Audio Session Reset**: `RecordingManager.resetAudioSession()`
- Deactivates the current audio session
- Waits 0.1 seconds for cleanup
- Reactivates the audio session
- This clears any hardware state issues

**UI Handling**: `PromptScreenView.handleRecordingButtonTap()`
- Catches `RecordingError.microphoneHardwareFailure`
- Displays alert: "Microphone hardware failure. Please try again."
- Provides two options:
  - **Try Again**: Resets audio session and retries recording
  - **Cancel**: Abandons the recording attempt

**User Experience**:
1. User attempts to start or complete recording
2. Microphone hardware fails
3. Alert appears with try again/cancel options
4. If user chooses Try Again, audio session is reset and recording restarts
5. If user chooses Cancel, recording is abandoned

### 3. No Heart Rate Data

**Location**: `RecordingManager.stopRecording()`

When no heart rate data is detected:
- The `BiometricService` returns a `BiometricSnapshot` with empty readings or zero average
- `RecordingManager` checks for this condition after stopping services
- Sets `noHeartRateWarning` flag to true
- **Recording is NOT cancelled** - it continues and saves with incomplete biometric data

**UI Handling**: `PromptScreenView` monitors `recordingManager.noHeartRateWarning`
- Displays warning alert: "No heart rate detected. Ensure watch is worn snugly."
- Message explains: "Recording was saved but may have incomplete biometric data."
- Warning auto-dismisses after 3 seconds
- User can continue to next prompt or re-record

**User Experience**:
1. User completes recording
2. System detects no heart rate data
3. Warning alert appears (non-blocking)
4. Recording is saved despite missing biometric data
5. User can choose to re-record or continue
6. Alert auto-dismisses after 3 seconds

### 4. Location Services Disabled

**Location**: `RecordingManager.startRecording()`

When location services are disabled at system level:
- `RecordingManager` checks `CLLocationManager.locationServicesEnabled()` before starting
- Throws `RecordingError.locationServicesDisabled` if disabled
- Recording does not start - no partial data is created

**UI Handling**: `PromptScreenView.handleRecordingButtonTap()`
- Catches `RecordingError.locationServicesDisabled`
- Displays alert: "Location Services are disabled. Enable in Settings > Privacy > Location Services"
- Provides two options:
  - **Open Settings**: Attempts to deep link to Location Services settings
  - **Cancel**: Abandons the recording attempt

**User Experience**:
1. User taps record button
2. System detects location services are disabled
3. Alert appears with specific instructions
4. If user chooses Open Settings, Settings app opens (deep link may not work on watchOS)
5. User enables location services and returns to app
6. User can retry recording

**Note**: Deep linking to specific settings pages may not work on watchOS. The Settings app will open, but the user may need to navigate manually to Privacy > Location Services.

### 5. Service Stop Failures

**Location**: `RecordingManager.stopRecording()`

When any service fails during stop operation:
- The `RecordingManager` uses a throwing task group to stop all services concurrently
- If any service throws an error during stop:
  - All remaining tasks are cancelled
  - `cancelAllServices()` is called to clean up
  - Recording state is reset
  - Throws `RecordingError.serviceStopFailed` with collected errors
- **All partial data is discarded** - no incomplete heartbeat is saved

**UI Handling**: `PromptScreenView.handleRecordingButtonTap()`
- Catches `RecordingError.serviceStopFailed`
- Displays alert: "Failed to complete recording. All data has been discarded."
- Provides "Try Again" option for immediate retry

**User Experience**:
1. User stops recording
2. One or more services fail during stop
3. All partial data is automatically discarded
4. Alert appears explaining the failure
5. User can retry recording immediately
6. No corrupt or partial data is saved

## Error Recovery

All error scenarios provide clear recovery paths:

| Error Type | Recovery Action | Data State |
|------------|----------------|------------|
| Insufficient Storage | Retry after freeing space or discard | Temporary data held in memory |
| Microphone Hardware | Reset audio session and retry | No data saved |
| No Heart Rate | Continue with warning | Recording saved with incomplete biometrics |
| Location Services Disabled | Enable in settings and retry | No data created |
| Service Stop Failed | Retry recording | All partial data discarded |

## Testing

### Unit Tests

**Test**: `testInsufficientStorageError()`
- Simulates storage quota exceeded
- Verifies error is thrown and handled correctly
- Confirms no data is saved

**Test**: `testMicrophoneHardwareFailure()`
- Simulates audio session setup failure
- Verifies all services are cancelled
- Confirms audio session reset works

**Test**: `testNoHeartRateDataWarning()`
- Simulates biometric service returning empty readings
- Verifies warning flag is set
- Confirms recording is still saved

**Test**: `testLocationServicesDisabled()`
- Simulates location services disabled at system level
- Verifies recording does not start
- Confirms appropriate error is thrown

**Test**: `testServiceStopFailureDiscardsData()`
- Simulates failure during service stop
- Verifies all partial data is discarded
- Confirms recording state is reset

### Integration Tests

**Test**: End-to-end error recovery flows
- Test each error scenario with actual UI interaction
- Verify alerts display correctly
- Confirm recovery actions work as expected

## Future Enhancements

Potential improvements:
- Automatic retry with exponential backoff for transient failures
- More detailed diagnostics for hardware failures
- Option to save recordings without specific data types (e.g., audio-only mode)
- Background storage cleanup to free space automatically
- Better deep linking support for watchOS settings

## Design Decisions

### Why allow continuation with no heart rate data?

Heart rate data is valuable but not critical for the core recording functionality. Users may have the watch loosely worn or have hardware issues. Rather than blocking the recording, we warn the user and allow them to decide whether to re-record or continue.

### Why discard all data on service stop failure?

Partial data could lead to corrupt or inconsistent heartbeats. By discarding all data when any service fails during stop, we maintain data integrity and ensure all heartbeats are complete and valid.

### Why reset audio session for microphone failures?

Audio session state can become corrupted due to hardware issues or system interruptions. Resetting the session clears this state and often resolves transient failures without requiring app restart.

### Why check location services before starting?

Checking location services at the system level before starting prevents wasted effort and provides immediate feedback to the user. This is more user-friendly than starting the recording and failing later.
