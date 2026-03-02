# Recording Validation Error Handling

## Overview

This document describes the error handling implementation for recording duration validation in the StepByStep Dating app.

## Requirements

- **Requirement 2.4**: Recording duration must be at least 3 seconds
- **Requirement 2.5**: Recording automatically stops at 300 seconds (5 minutes) maximum
- **Requirement 12.2**: Display appropriate error messages with retry options

## Implementation

### 1. Recording Too Short (< 3 seconds)

**Location**: `AudioCaptureService.stopCapture()`

When a user stops recording before the minimum duration:
- The `AudioCaptureService` validates the duration
- Throws `AudioCaptureError.recordingTooShort`
- Automatically cleans up the invalid recording file
- `RecordingManager` catches this and throws `RecordingError.recordingTooShort`

**UI Handling**: `PromptScreenView.handleRecordingButtonTap()`
- Catches `RecordingError.recordingTooShort`
- Displays alert: "Recording must be at least 3 seconds"
- Provides "Try Again" button for immediate retry
- User can start a new recording without any additional steps

### 2. Recording Too Long (Auto-stop at 300 seconds)

**Location**: `AudioCaptureService.setupAutoStopTimer()`

When recording reaches maximum duration:
- A timer in `AudioCaptureService` automatically stops the audio recording
- The audio session is deactivated
- `RecordingManager` monitors `audioService.$isCapturing` for changes
- When auto-stop is detected, `handleAutoStop()` is called

**Auto-Stop Handler**: `RecordingManager.handleAutoStop()`
- Stops location and biometric services
- Resets recording state
- Sets `autoStoppedRecording` flag to `true`

**UI Handling**: `PromptScreenView` monitors `recordingManager.autoStoppedRecording`
- Displays alert: "Recording automatically stopped at 5 minutes maximum"
- Provides "Try Again" button for immediate retry
- Resets the auto-stop flag after displaying the message

## User Experience

### Recording Too Short Flow
1. User taps record button
2. User taps stop button before 3 seconds
3. Alert appears: "Recording must be at least 3 seconds"
4. User taps "Try Again"
5. User can immediately start a new recording

### Auto-Stop Flow
1. User taps record button
2. Recording continues for 5 minutes
3. Recording automatically stops
4. Alert appears: "Recording automatically stopped at 5 minutes maximum"
5. User taps "Try Again"
6. User can immediately start a new recording

## Testing

### Unit Tests

**Test**: `testStopRecordingThrowsErrorWhenTooShort()`
- Verifies that stopping before 3 seconds throws `RecordingError.recordingTooShort`
- Confirms all services are stopped and state is reset

**Test**: `testAutoStopNotificationWhenRecordingReachesMaxDuration()`
- Simulates auto-stop by manually stopping audio service
- Verifies `autoStoppedRecording` flag is set
- Confirms all services are stopped

### Property Tests

The existing property tests validate:
- **Property 1: Recording Atomicity** - Ensures no partial data is saved on error
- **Property 2: Data Consistency** - Validates duration matching when successful

## Error Recovery

Both error scenarios provide immediate recovery:
- No manual cleanup required
- Recording state is automatically reset
- User can retry immediately
- No data corruption or partial saves

## Future Enhancements

Potential improvements:
- Visual countdown when approaching 5-minute limit (e.g., at 4:30)
- Option to save partial recording if user wants to keep it
- Configurable maximum duration per user preference
