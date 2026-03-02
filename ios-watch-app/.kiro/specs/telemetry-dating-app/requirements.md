# Requirements Document: StepByStep Dating

## Introduction

StepByStep Dating is a watchOS application that transforms an existing workout tracking app into a social connection platform. The app captures authentic moments through "telemetry heartbeats" - multi-dimensional snapshots combining audio recordings, location data, and biometric information. Users progress through a 4-screen flow with specific prompts designed to reveal personality, lifestyle, and emotional state, creating rich profiles for potential matches.

## Glossary

- **System**: The StepByStep Dating watchOS application
- **Telemetry_Heartbeat**: A composite data structure containing synchronized audio, location, and biometric data captured during a recording session
- **Recording_Session**: The period during which the System actively captures audio, location, and biometric data
- **Prompt_Screen**: One of four screens displaying a specific question to guide user recording
- **Recording_Manager**: The component that orchestrates simultaneous capture of audio, location, and biometric data
- **Audio_Service**: The component responsible for capturing audio from the watch microphone
- **Location_Service**: The component responsible for tracking GPS location during recording
- **Biometric_Service**: The component responsible for monitoring heart rate and HRV via HealthKit
- **Storage_Manager**: The component responsible for persisting telemetry heartbeats to local storage
- **Navigation_Controller**: The component managing transitions between the four prompt screens
- **User**: The person wearing the Apple Watch and using the app
- **Biometric_Snapshot**: Aggregated heart rate statistics from a recording session
- **Location_Snapshot**: Aggregated location data including coordinates and distance traveled
- **Permission_Status**: The authorization state for microphone, location, and HealthKit access

## Requirements

### Requirement 1: Four-Screen Recording Flow

**User Story:** As a user, I want to progress through four distinct prompts, so that I can create a complete profile with varied responses.

#### Acceptance Criteria

1. WHEN the User launches the app THEN the System SHALL display Screen 1 with prompt "TELL ME HOW YOU GO"
2. WHEN the User completes a recording on any screen THEN the System SHALL allow navigation to the next screen
3. THE System SHALL display exactly four Prompt_Screens in sequence with prompts: "TELL ME HOW YOU GO", "TELL ME HOW YOU GOT THERE", "TELL ME HOW YOU GOT THERE", "TELL ME HOW YOU FEEL"
4. WHEN the User navigates between screens THEN the System SHALL animate transitions with horizontal slide animation lasting 0.3 seconds
5. WHEN the User is on Screen 1 THEN the System SHALL prevent backward navigation
6. WHEN the User is on Screen 4 and completes recording THEN the System SHALL display completion view

### Requirement 2: Audio Capture

**User Story:** As a user, I want to record audio responses to prompts, so that I can express myself authentically through voice.

#### Acceptance Criteria

1. WHEN the User taps the record button THEN the Audio_Service SHALL start capturing audio from the watch microphone
2. WHEN audio capture is active THEN the Audio_Service SHALL stream audio directly to file using AAC codec at 64kbps
3. WHEN the User stops recording THEN the Audio_Service SHALL return the file URL of the recorded audio
4. WHEN recording duration exceeds 300 seconds THEN the System SHALL automatically stop recording
5. WHEN recording duration is less than 3 seconds THEN the System SHALL reject the recording and display error message
6. WHEN the User has not granted microphone permission THEN the Audio_Service SHALL throw permission error

### Requirement 3: Location Tracking

**User Story:** As a user, I want my location captured during recording, so that my heartbeats reflect where I was during authentic moments.

#### Acceptance Criteria

1. WHEN the User starts recording THEN the Location_Service SHALL begin tracking GPS location
2. WHILE location tracking is active THEN the Location_Service SHALL collect location updates at maximum 1 point per second
3. WHEN the User stops recording THEN the Location_Service SHALL return location history containing all captured coordinates
4. WHEN creating a Location_Snapshot THEN the System SHALL calculate total distance traveled in meters
5. WHEN creating a Location_Snapshot THEN the System SHALL calculate average speed in meters per second
6. THE Location_Service SHALL validate that all coordinates have latitude between -90 and 90 degrees and longitude between -180 and 180 degrees
7. WHEN the User has not granted location permission THEN the Location_Service SHALL throw permission error

### Requirement 4: Biometric Monitoring

**User Story:** As a user, I want my heart rate captured during recording, so that my emotional and physical state is reflected in my heartbeats.

#### Acceptance Criteria

1. WHEN the User starts recording THEN the Biometric_Service SHALL start monitoring heart rate via HealthKit
2. WHILE biometric monitoring is active THEN the Biometric_Service SHALL collect heart rate readings and update display at 1Hz frequency
3. WHEN the User stops recording THEN the Biometric_Service SHALL return a Biometric_Snapshot containing aggregated statistics
4. WHEN creating a Biometric_Snapshot THEN the System SHALL calculate average heart rate from all readings
5. WHEN creating a Biometric_Snapshot THEN the System SHALL identify minimum and maximum heart rate values
6. THE System SHALL validate that all heart rate values are between 30 and 220 BPM
7. THE System SHALL ensure that minimum heart rate is less than or equal to average heart rate and average heart rate is less than or equal to maximum heart rate
8. WHEN the User has not granted HealthKit permission THEN the Biometric_Service SHALL throw permission error

### Requirement 5: Synchronized Recording Orchestration

**User Story:** As a user, I want all three data types captured simultaneously, so that my heartbeats are complete and synchronized snapshots.

#### Acceptance Criteria

1. WHEN the User starts recording THEN the Recording_Manager SHALL start Audio_Service, Location_Service, and Biometric_Service concurrently
2. WHEN the User stops recording THEN the Recording_Manager SHALL stop all three services concurrently
3. IF any service fails during recording THEN the Recording_Manager SHALL cancel all services and discard partial data
4. WHEN creating a Telemetry_Heartbeat THEN the System SHALL ensure audio duration matches biometric recording duration within 1 second tolerance
5. THE Recording_Manager SHALL prevent starting a new recording while another recording is in progress
6. WHEN recording is active THEN the System SHALL update duration timer display at 0.1 second intervals

### Requirement 6: Telemetry Heartbeat Creation

**User Story:** As a user, I want my recordings saved as complete heartbeats, so that I can review and share them later.

#### Acceptance Criteria

1. WHEN the User completes a valid recording THEN the System SHALL create a Telemetry_Heartbeat with unique identifier
2. WHEN creating a Telemetry_Heartbeat THEN the System SHALL include the prompt identifier, prompt text, audio file URL, audio duration, Location_Snapshot, and Biometric_Snapshot
3. WHEN creating a Telemetry_Heartbeat THEN the System SHALL set timestamp to current time
4. WHEN creating a Telemetry_Heartbeat THEN the System SHALL initialize sync status to false
5. THE System SHALL validate that audio file URL points to an existing readable file
6. THE System SHALL validate that audio duration is greater than 0 and less than or equal to 300 seconds

### Requirement 7: Local Data Persistence

**User Story:** As a user, I want my heartbeats saved locally on my watch, so that my personal data remains private and accessible offline.

#### Acceptance Criteria

1. WHEN a Telemetry_Heartbeat is created THEN the Storage_Manager SHALL save it to local storage
2. WHEN saving a Telemetry_Heartbeat THEN the Storage_Manager SHALL copy the audio file to permanent location in format `documents/heartbeats/{heartbeatId}/audio.m4a`
3. WHEN saving a Telemetry_Heartbeat with a prompt identifier that already exists THEN the Storage_Manager SHALL replace the previous heartbeat for that prompt
4. WHEN the User requests a heartbeat for a specific prompt THEN the Storage_Manager SHALL return the saved Telemetry_Heartbeat or null if none exists
5. WHEN the User requests all heartbeats THEN the Storage_Manager SHALL return array of all saved Telemetry_Heartbeats
6. WHEN the User deletes a heartbeat THEN the Storage_Manager SHALL remove both the heartbeat data and associated audio file
7. THE Storage_Manager SHALL encrypt audio files at rest using iOS Data Protection API with complete file protection

### Requirement 8: Permission Management

**User Story:** As a user, I want to grant necessary permissions once, so that I can use the app without repeated interruptions.

#### Acceptance Criteria

1. WHEN the User launches the app for the first time THEN the System SHALL request microphone, location, and HealthKit permissions
2. WHEN requesting permissions THEN the System SHALL display rationale explaining why each permission is needed
3. WHEN any required permission is denied THEN the System SHALL disable recording functionality
4. WHEN all permissions are granted THEN the System SHALL enable recording functionality
5. WHEN the app returns to foreground THEN the System SHALL check permission status and update recording availability
6. WHEN permissions are denied THEN the System SHALL provide "Open Settings" button with deep link to system settings

### Requirement 9: Recording UI Feedback

**User Story:** As a user, I want clear visual feedback during recording, so that I know the system is capturing my heartbeat.

#### Acceptance Criteria

1. WHEN recording is inactive THEN the System SHALL display orange circular button with microphone icon
2. WHEN the User taps the record button THEN the System SHALL change icon to stop symbol and start pulsing animation
3. WHILE recording is active THEN the System SHALL animate button scale from 1.0 to 1.1 with 0.8 second ease-in-out repeat
4. WHILE recording is active THEN the System SHALL display current heart rate in 48pt orange text above the button
5. WHILE recording is active THEN the System SHALL display recording duration in MM:SS format below the button
6. WHEN a prompt is completed THEN the System SHALL display orange checkmark icon in top-right corner of that screen
7. WHEN heart rate data is unavailable THEN the System SHALL display "---" placeholder instead of numeric value

### Requirement 10: Beehiiv-Inspired Visual Design

**User Story:** As a user, I want a clean, modern interface, so that the app feels polished and enjoyable to use.

#### Acceptance Criteria

1. THE System SHALL use Flyers/Amazon Orange color (#FF9900) as primary accent color for all interactive elements
2. THE System SHALL display prompt text in System Rounded font, Bold weight, 24pt size, white color
3. THE System SHALL use pure black background (#000000) for all screens to optimize OLED display
4. THE System SHALL display recording button as 80pt diameter circle filled with orange color
5. THE System SHALL display page indicators at bottom of screen showing 4 dots with active screen in orange and inactive in gray
6. THE System SHALL use System Monospaced font for duration timer display
7. WHEN displaying heart rate THEN the System SHALL use System Rounded font, Bold weight, 48pt size, orange color

### Requirement 11: Navigation Controls

**User Story:** As a user, I want intuitive navigation between screens, so that I can easily move through the recording flow.

#### Acceptance Criteria

1. WHEN the User swipes left on any screen except Screen 4 THEN the System SHALL navigate to the next screen
2. WHEN the User swipes right on any screen except Screen 1 THEN the System SHALL navigate to the previous screen
3. WHEN the User navigates to a new screen THEN the System SHALL preserve the recording state of previous screens
4. THE System SHALL display current screen position using page indicator dots at bottom of screen
5. WHEN the User is on Screen 4 and swipes left THEN the System SHALL display completion view instead of navigating forward

### Requirement 12: Error Handling and Recovery

**User Story:** As a user, I want clear error messages and recovery options, so that I can resolve issues and continue using the app.

#### Acceptance Criteria

1. WHEN recording fails due to insufficient storage THEN the System SHALL display error message "Not enough storage space" and provide retry option
2. WHEN recording is stopped before minimum duration THEN the System SHALL display error message "Recording must be at least 3 seconds" and allow immediate retry
3. WHEN microphone hardware fails THEN the System SHALL stop all services, display error message, and allow retry after resetting audio session
4. WHEN no heart rate data is detected during recording THEN the System SHALL display warning "No heart rate detected. Ensure watch is worn snugly" but allow recording to continue
5. WHEN location services are disabled at system level THEN the System SHALL display specific error with deep link to Location Services settings
6. IF any service fails during stopRecording THEN the System SHALL discard all partial data and reset recording state

### Requirement 13: Data Validation

**User Story:** As a developer, I want all data validated before persistence, so that the system maintains data integrity.

#### Acceptance Criteria

1. WHEN creating a Telemetry_Heartbeat THEN the System SHALL validate that prompt identifier is non-null and matches one of the four configured prompts
2. WHEN creating a Location_Snapshot THEN the System SHALL validate that location history contains at least one coordinate
3. WHEN creating a Biometric_Snapshot THEN the System SHALL validate that readings array contains at least one heart rate reading
4. WHEN calculating distance THEN the System SHALL validate that result is greater than or equal to zero
5. WHEN calculating average speed THEN the System SHALL validate that result is greater than or equal to zero
6. THE System SHALL reject any Telemetry_Heartbeat with timestamp in the future

### Requirement 14: Performance Optimization

**User Story:** As a user, I want the app to be battery efficient, so that I can use it throughout the day without draining my watch.

#### Acceptance Criteria

1. WHEN recording stops THEN the System SHALL immediately stop all three capture services to conserve battery
2. THE Location_Service SHALL disable background location updates to prevent battery drain
3. THE System SHALL limit location updates to maximum 1 point per second to reduce GPS power consumption
4. THE System SHALL update heart rate display at 1Hz frequency instead of processing every HealthKit update
5. THE Audio_Service SHALL stream audio directly to file without buffering in memory
6. WHEN the User navigates away from recording screen THEN the System SHALL cancel any active recording to prevent background battery drain

### Requirement 15: Storage Management

**User Story:** As a user, I want to manage storage usage, so that the app doesn't consume excessive space on my watch.

#### Acceptance Criteria

1. THE Audio_Service SHALL compress audio using AAC codec at 64kbps to minimize file size
2. THE System SHALL limit total storage for all heartbeats to 100MB maximum
3. WHEN storage usage approaches limit THEN the System SHALL display warning to user
4. WHEN the User deletes a heartbeat THEN the System SHALL immediately remove audio file to free storage space
5. THE System SHALL display current storage usage in settings view
6. THE Location_Service SHALL limit location history to maximum 300 points per recording to reduce storage

### Requirement 16: Transformation from Existing App

**User Story:** As a developer, I want to reuse existing HealthKit integration, so that I can leverage proven workout tracking functionality.

#### Acceptance Criteria

1. THE Biometric_Service SHALL reuse existing HKWorkoutSession and HKLiveWorkoutBuilder setup from WorkoutManager
2. THE Biometric_Service SHALL reuse existing HealthKit authorization flow from WorkoutManager
3. THE Biometric_Service SHALL reuse existing heart rate and HRV monitoring logic from WorkoutManager
4. THE System SHALL remove WCSession and Mac connectivity code from the existing app
5. THE System SHALL remove emotion classification functionality from the existing app
6. THE System SHALL replace single-screen performance display with four-screen prompt flow

### Requirement 17: Concurrent Service Coordination

**User Story:** As a developer, I want services to start and stop atomically, so that recordings are always complete or fully discarded.

#### Acceptance Criteria

1. WHEN starting recording THEN the Recording_Manager SHALL use concurrent async operations to start all three services simultaneously
2. WHEN stopping recording THEN the Recording_Manager SHALL use concurrent async operations to stop all three services simultaneously
3. IF Audio_Service fails to start THEN the Recording_Manager SHALL cancel Location_Service and Biometric_Service startup
4. IF any service fails during stop operation THEN the Recording_Manager SHALL throw error and prevent Telemetry_Heartbeat creation
5. THE Recording_Manager SHALL ensure that recording state transitions are atomic and thread-safe

### Requirement 18: Real-Time Monitoring Display

**User Story:** As a user, I want to see my heart rate in real-time during recording, so that I can gauge my emotional and physical state.

#### Acceptance Criteria

1. WHEN recording starts THEN the System SHALL display heart rate with scale and opacity transition animation
2. WHILE recording is active THEN the System SHALL update heart rate display every 1 second
3. WHEN heart rate value changes THEN the System SHALL update display without animation to avoid jittery appearance
4. WHEN recording stops THEN the System SHALL hide heart rate display with fade-out animation
5. THE System SHALL display heart rate as integer value without decimal places

### Requirement 19: Completion Tracking

**User Story:** As a user, I want to see which prompts I've completed, so that I can track my progress through the four-screen flow.

#### Acceptance Criteria

1. WHEN the User completes a recording for a prompt THEN the System SHALL mark that prompt as completed
2. WHEN the User navigates to a completed prompt screen THEN the System SHALL display orange checkmark icon in top-right corner
3. WHEN the User completes all four prompts THEN the System SHALL calculate profile completion as 100%
4. THE System SHALL allow the User to re-record any prompt, replacing the previous recording
5. WHEN the User re-records a prompt THEN the System SHALL maintain completion status for that prompt

### Requirement 20: Audio File Management

**User Story:** As a developer, I want audio files organized systematically, so that storage is maintainable and files are easily located.

#### Acceptance Criteria

1. WHEN saving an audio file THEN the Storage_Manager SHALL create directory structure `documents/heartbeats/{heartbeatId}/`
2. WHEN saving an audio file THEN the Storage_Manager SHALL name the file `audio.m4a`
3. WHEN copying audio file to permanent location THEN the Storage_Manager SHALL verify that source file exists and is readable
4. IF audio file already exists at destination THEN the Storage_Manager SHALL overwrite it when replacing a prompt recording
5. WHEN deleting a heartbeat THEN the Storage_Manager SHALL remove the entire heartbeat directory including audio file
6. THE Storage_Manager SHALL use FileManager for all file operations to ensure proper error handling
