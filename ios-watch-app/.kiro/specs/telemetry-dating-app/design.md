# Design Document: StepByStep Dating

## Overview

StepByStep Dating transforms an existing watchOS workout tracking application into a social connection platform that captures authentic moments through "telemetry heartbeats" - combined location and audio recordings paired with biometric data. The app features a 4-screen flow with specific prompts designed to capture different aspects of a user's experience, creating a rich profile for potential matches. The UI draws inspiration from Beehiiv's clean, modern aesthetic with Flyers/Amazon Orange (#FF9900) as the primary accent color.

The transformation leverages the existing HealthKit integration and workout session management while replacing performance metrics display with a prompt-driven recording interface. Each screen presents a specific question, allowing users to record audio responses while simultaneously capturing location data and heart rate telemetry, creating multi-dimensional "heartbeat" snapshots that reveal personality, lifestyle, and emotional state.

## Architecture

```mermaid
graph TD
    A[App Entry Point] --> B[Navigation Controller]
    B --> C[Screen 1: How You Go]
    B --> D[Screen 2: How You Got There]
    B --> E[Screen 3: How You Got There Again]
    B --> F[Screen 4: How You Feel]
    
    C --> G[Recording Manager]
    D --> G
    E --> G
    F --> G
    
    G --> H[Audio Capture Service]
    G --> I[Location Service]
    G --> J[Biometric Service]
    
    J --> K[HealthKit Integration]
    H --> L[Telemetry Heartbeat Model]
    I --> L
    J --> L
    
    L --> M[Storage Manager]
    M --> N[Local Persistence]
    M --> O[Cloud Sync Optional]
    
    B --> P[Profile View]
    P --> L
```


## Main Workflow

```mermaid
sequenceDiagram
    participant U as User
    participant N as NavigationController
    participant S as PromptScreen
    participant R as RecordingManager
    participant A as AudioService
    participant L as LocationService
    participant B as BiometricService
    participant T as TelemetryHeartbeat
    participant ST as StorageManager
    
    U->>N: Launch App
    N->>S: Display Screen 1
    U->>S: Tap Record Button
    S->>R: startRecording(promptId)
    R->>A: startAudioCapture()
    R->>L: startLocationTracking()
    R->>B: startBiometricMonitoring()
    
    B->>B: Monitor heart rate via HealthKit
    L->>L: Track location updates
    A->>A: Record audio
    
    U->>S: Tap Stop Button
    S->>R: stopRecording()
    R->>A: stopAudioCapture()
    R->>L: stopLocationTracking()
    R->>B: stopBiometricMonitoring()
    
    R->>T: Create TelemetryHeartbeat
    T->>ST: save(heartbeat)
    ST-->>S: Confirmation
    S->>N: Navigate to next screen
```

## Components and Interfaces

### Component 1: NavigationController

**Purpose**: Manages the 4-screen flow and coordinates transitions between prompt screens.

**Interface**:
```swift
protocol NavigationControllerProtocol {
    var currentScreenIndex: Int { get set }
    var screens: [PromptScreen] { get }
    
    func navigateToNext()
    func navigateToPrevious()
    func navigateToScreen(index: Int)
    func resetToStart()
}

class NavigationController: ObservableObject, NavigationControllerProtocol {
    @Published var currentScreenIndex: Int = 0
    let screens: [PromptScreen]
    
    init()
    func navigateToNext()
    func navigateToPrevious()
    func navigateToScreen(index: Int)
    func resetToStart()
}
```

**Responsibilities**:
- Maintain current screen state
- Handle navigation gestures (swipe, button taps)
- Coordinate screen transitions with animations
- Track completion status of each screen


### Component 2: PromptScreen

**Purpose**: Displays a specific prompt and manages the recording interface for that prompt.

**Interface**:
```swift
struct PromptScreen: Identifiable {
    let id: UUID
    let promptText: String
    let promptNumber: Int
    var isCompleted: Bool
    var associatedHeartbeat: TelemetryHeartbeat?
}

struct PromptScreenView: View {
    let prompt: PromptScreen
    @StateObject var recordingManager: RecordingManager
    @State private var isRecording: Bool = false
    
    var body: some View
}
```

**Responsibilities**:
- Display prompt text in Beehiiv-inspired typography
- Show recording button with orange accent color
- Provide visual feedback during recording (pulsing animation, timer)
- Display completion status
- Show preview of recorded heartbeat


### Component 3: RecordingManager

**Purpose**: Orchestrates the simultaneous capture of audio, location, and biometric data.

**Interface**:
```swift
protocol RecordingManagerProtocol {
    var isRecording: Bool { get }
    var currentHeartRate: Double { get }
    var recordingDuration: TimeInterval { get }
    
    func startRecording(for promptId: UUID) async throws
    func stopRecording() async throws -> TelemetryHeartbeat
    func cancelRecording()
}

class RecordingManager: NSObject, ObservableObject, RecordingManagerProtocol {
    @Published var isRecording: Bool = false
    @Published var currentHeartRate: Double = 0
    @Published var recordingDuration: TimeInterval = 0
    
    private let audioService: AudioCaptureService
    private let locationService: LocationService
    private let biometricService: BiometricService
    
    init(audioService: AudioCaptureService, 
         locationService: LocationService, 
         biometricService: BiometricService)
    
    func startRecording(for promptId: UUID) async throws
    func stopRecording() async throws -> TelemetryHeartbeat
    func cancelRecording()
}
```

**Responsibilities**:
- Coordinate all three capture services
- Aggregate data into TelemetryHeartbeat model
- Handle errors from any service gracefully
- Provide real-time feedback (heart rate, duration)
- Manage recording state and lifecycle


### Component 4: AudioCaptureService

**Purpose**: Records audio from the watch microphone.

**Interface**:
```swift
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
    
    func startCapture() throws
    func stopCapture() throws -> URL
    func requestMicrophonePermission() async -> Bool
}
```

**Responsibilities**:
- Request microphone permissions
- Configure audio session for watchOS
- Record audio to temporary file
- Monitor audio levels for visual feedback
- Return file URL upon completion


### Component 5: LocationService

**Purpose**: Captures location data during recording.

**Interface**:
```swift
protocol LocationServiceProtocol {
    var currentLocation: CLLocation? { get }
    var isTracking: Bool { get }
    
    func startTracking()
    func stopTracking() -> [CLLocation]
    func requestLocationPermission() async -> Bool
}

class LocationService: NSObject, ObservableObject, LocationServiceProtocol {
    @Published var currentLocation: CLLocation?
    @Published var isTracking: Bool = false
    
    private let locationManager: CLLocationManager
    private var locationHistory: [CLLocation] = []
    
    func startTracking()
    func stopTracking() -> [CLLocation]
    func requestLocationPermission() async -> Bool
}
```

**Responsibilities**:
- Request location permissions
- Track location updates during recording
- Store location history for the recording session
- Provide current location for real-time display
- Handle location accuracy and battery optimization


### Component 6: BiometricService

**Purpose**: Captures heart rate and HRV data from HealthKit during recording.

**Interface**:
```swift
protocol BiometricServiceProtocol {
    var currentHeartRate: Double { get }
    var currentHRV: Double { get }
    var isMonitoring: Bool { get }
    
    func startMonitoring() throws
    func stopMonitoring() -> BiometricSnapshot
    func requestHealthKitPermission() async -> Bool
}

class BiometricService: NSObject, ObservableObject, BiometricServiceProtocol {
    @Published var currentHeartRate: Double = 0
    @Published var currentHRV: Double = 0
    @Published var isMonitoring: Bool = false
    
    private let healthStore: HKHealthStore
    private var workoutSession: HKWorkoutSession?
    private var workoutBuilder: HKLiveWorkoutBuilder?
    private var biometricReadings: [BiometricReading] = []
    
    func startMonitoring() throws
    func stopMonitoring() -> BiometricSnapshot
    func requestHealthKitPermission() async -> Bool
}
```

**Responsibilities**:
- Reuse existing WorkoutManager HealthKit integration
- Monitor heart rate in real-time during recording
- Capture HRV data when available
- Aggregate biometric readings into snapshot
- Handle HealthKit authorization


### Component 7: StorageManager

**Purpose**: Persists telemetry heartbeats locally and manages data lifecycle.

**Interface**:
```swift
protocol StorageManagerProtocol {
    func save(_ heartbeat: TelemetryHeartbeat) async throws
    func fetch(promptId: UUID) async throws -> TelemetryHeartbeat?
    func fetchAll() async throws -> [TelemetryHeartbeat]
    func delete(_ heartbeatId: UUID) async throws
    func updateSyncStatus(_ heartbeatId: UUID, synced: Bool) async throws
}

class StorageManager: StorageManagerProtocol {
    private let fileManager: FileManager
    private let documentsDirectory: URL
    
    func save(_ heartbeat: TelemetryHeartbeat) async throws
    func fetch(promptId: UUID) async throws -> TelemetryHeartbeat?
    func fetchAll() async throws -> [TelemetryHeartbeat]
    func delete(_ heartbeatId: UUID) async throws
    func updateSyncStatus(_ heartbeatId: UUID, synced: Bool) async throws
}
```

**Responsibilities**:
- Save heartbeats to local storage
- Manage audio file storage
- Provide retrieval methods for UI
- Handle data cleanup and lifecycle
- Track sync status for future cloud integration


## Data Models

### Model 1: TelemetryHeartbeat

```swift
struct TelemetryHeartbeat: Identifiable, Codable {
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
    
    init(promptId: UUID, 
         promptText: String, 
         audioFileURL: URL, 
         audioDuration: TimeInterval,
         locationSnapshot: LocationSnapshot, 
         biometricSnapshot: BiometricSnapshot)
}
```

**Validation Rules**:
- `id` must be unique UUID
- `promptId` must match one of the 4 screen prompts
- `audioFileURL` must point to valid audio file
- `audioDuration` must be > 0 and < 300 seconds (5 min max)
- `locationSnapshot` must have valid coordinates
- `biometricSnapshot` must have at least one heart rate reading
- `timestamp` must not be in the future


### Model 2: LocationSnapshot

```swift
struct LocationSnapshot: Codable {
    let startLocation: Coordinate
    let endLocation: Coordinate
    let locationHistory: [Coordinate]
    let totalDistance: Double // meters
    let averageSpeed: Double // m/s
    
    struct Coordinate: Codable {
        let latitude: Double
        let longitude: Double
        let altitude: Double
        let timestamp: Date
        let horizontalAccuracy: Double
    }
    
    init(locations: [CLLocation])
}
```

**Validation Rules**:
- `startLocation` and `endLocation` must have valid lat/long (-90 to 90, -180 to 180)
- `locationHistory` must contain at least 1 coordinate
- `totalDistance` must be >= 0
- `averageSpeed` must be >= 0
- `horizontalAccuracy` should be < 100 meters for quality data


### Model 3: BiometricSnapshot

```swift
struct BiometricSnapshot: Codable {
    let averageHeartRate: Double
    let minHeartRate: Double
    let maxHeartRate: Double
    let heartRateVariability: Double?
    let readings: [BiometricReading]
    let recordingDuration: TimeInterval
    
    struct BiometricReading: Codable {
        let timestamp: Date
        let heartRate: Double
        let hrv: Double?
    }
    
    init(readings: [BiometricReading])
}
```

**Validation Rules**:
- `averageHeartRate` must be between 30-220 BPM (physiological range)
- `minHeartRate` must be <= `averageHeartRate`
- `maxHeartRate` must be >= `averageHeartRate`
- `heartRateVariability` if present, must be between 0-200 ms
- `readings` must contain at least 1 reading
- `recordingDuration` must match the time span of readings


### Model 4: AppConfiguration

```swift
struct AppConfiguration {
    static let prompts: [PromptConfiguration] = [
        PromptConfiguration(number: 1, text: "TELL ME HOW YOU GO"),
        PromptConfiguration(number: 2, text: "TELL ME HOW YOU GOT THERE"),
        PromptConfiguration(number: 3, text: "TELL ME HOW YOU GOT THERE"),
        PromptConfiguration(number: 4, text: "TELL ME HOW YOU FEEL")
    ]
    
    static let primaryColor = Color(hex: "#FF9900") // Flyers/Amazon Orange
    static let maxRecordingDuration: TimeInterval = 300 // 5 minutes
    static let minRecordingDuration: TimeInterval = 3 // 3 seconds
}

struct PromptConfiguration: Identifiable {
    let id = UUID()
    let number: Int
    let text: String
}
```

**Validation Rules**:
- `prompts` array must contain exactly 4 prompts
- Each prompt must have unique number (1-4)
- Prompt text must not be empty
- Color hex must be valid 6-character hex code


## Algorithmic Pseudocode

### Main Recording Algorithm

```swift
func startRecording(for promptId: UUID) async throws {
    // Preconditions:
    // - User has granted microphone, location, and HealthKit permissions
    // - No recording is currently in progress
    // - promptId corresponds to valid prompt
    
    guard !isRecording else {
        throw RecordingError.alreadyRecording
    }
    
    // Step 1: Initialize recording state
    isRecording = true
    recordingStartTime = Date()
    currentPromptId = promptId
    
    // Step 2: Start all capture services concurrently
    async let audioStart = audioService.startCapture()
    async let locationStart = locationService.startTracking()
    async let biometricStart = biometricService.startMonitoring()
    
    // Wait for all services to start
    try await (audioStart, locationStart, biometricStart)
    
    // Step 3: Start duration timer
    startDurationTimer()
    
    // Postconditions:
    // - isRecording == true
    // - All three services are actively capturing
    // - Timer is running
    // - currentPromptId is set
}
```

**Preconditions:**
- User has granted all required permissions (microphone, location, HealthKit)
- `isRecording` is false (no active recording)
- `promptId` is valid and corresponds to one of the 4 prompts
- All services (audio, location, biometric) are initialized

**Postconditions:**
- `isRecording` is true
- All three capture services are actively running
- Duration timer is started
- `currentPromptId` is set to the provided promptId
- `recordingStartTime` is set to current timestamp

**Loop Invariants:** N/A (no loops in this function)


### Stop Recording Algorithm

```swift
func stopRecording() async throws -> TelemetryHeartbeat {
    // Preconditions:
    // - Recording is currently in progress (isRecording == true)
    // - Recording duration >= minRecordingDuration
    
    guard isRecording else {
        throw RecordingError.notRecording
    }
    
    let duration = Date().timeIntervalSince(recordingStartTime)
    guard duration >= AppConfiguration.minRecordingDuration else {
        throw RecordingError.recordingTooShort
    }
    
    // Step 1: Stop all capture services concurrently
    async let audioURL = audioService.stopCapture()
    async let locations = locationService.stopTracking()
    async let biometrics = biometricService.stopMonitoring()
    
    // Wait for all services to complete
    let (audioFileURL, locationHistory, biometricSnapshot) = try await (audioURL, locations, biometrics)
    
    // Step 2: Create location snapshot
    let locationSnapshot = LocationSnapshot(locations: locationHistory)
    
    // Step 3: Get prompt text
    guard let prompt = AppConfiguration.prompts.first(where: { $0.id == currentPromptId }) else {
        throw RecordingError.invalidPromptId
    }
    
    // Step 4: Create telemetry heartbeat
    let heartbeat = TelemetryHeartbeat(
        promptId: currentPromptId,
        promptText: prompt.text,
        audioFileURL: audioFileURL,
        audioDuration: duration,
        locationSnapshot: locationSnapshot,
        biometricSnapshot: biometricSnapshot
    )
    
    // Step 5: Save to storage
    try await storageManager.save(heartbeat)
    
    // Step 6: Reset recording state
    isRecording = false
    stopDurationTimer()
    currentPromptId = nil
    
    // Postconditions:
    // - isRecording == false
    // - Valid TelemetryHeartbeat is created and saved
    // - All services are stopped
    // - Recording state is reset
    
    return heartbeat
}
```

**Preconditions:**
- `isRecording` is true (recording in progress)
- Recording duration is >= `minRecordingDuration` (3 seconds)
- All capture services are running
- `currentPromptId` is set and valid

**Postconditions:**
- `isRecording` is false
- All three capture services are stopped
- Valid `TelemetryHeartbeat` object is created with all required data
- Heartbeat is persisted to storage
- Recording state is reset (timer stopped, promptId cleared)
- Returns the created `TelemetryHeartbeat`

**Loop Invariants:** N/A (no loops in this function)


### Navigation Algorithm

```swift
func navigateToNext() {
    // Preconditions:
    // - currentScreenIndex is valid (0-3)
    // - Current screen's heartbeat is recorded (optional check)
    
    guard currentScreenIndex < screens.count - 1 else {
        // Already at last screen, show completion
        showCompletionView()
        return
    }
    
    // Step 1: Increment screen index
    currentScreenIndex += 1
    
    // Step 2: Trigger navigation animation
    withAnimation(.easeInOut(duration: 0.3)) {
        // SwiftUI will handle the view transition
    }
    
    // Postconditions:
    // - currentScreenIndex is incremented by 1
    // - New screen is displayed
    // - Navigation animation is triggered
}

func navigateToPrevious() {
    // Preconditions:
    // - currentScreenIndex is valid (0-3)
    
    guard currentScreenIndex > 0 else {
        // Already at first screen
        return
    }
    
    // Step 1: Decrement screen index
    currentScreenIndex -= 1
    
    // Step 2: Trigger navigation animation
    withAnimation(.easeInOut(duration: 0.3)) {
        // SwiftUI will handle the view transition
    }
    
    // Postconditions:
    // - currentScreenIndex is decremented by 1
    // - Previous screen is displayed
    // - Navigation animation is triggered
}
```

**Preconditions (navigateToNext):**
- `currentScreenIndex` is within valid range (0-3)
- Navigation controller is initialized with screens array

**Postconditions (navigateToNext):**
- If not at last screen: `currentScreenIndex` is incremented by 1, new screen displayed
- If at last screen: completion view is shown
- Navigation animation is triggered

**Preconditions (navigateToPrevious):**
- `currentScreenIndex` is within valid range (0-3)

**Postconditions (navigateToPrevious):**
- If not at first screen: `currentScreenIndex` is decremented by 1, previous screen displayed
- If at first screen: no change occurs
- Navigation animation is triggered

**Loop Invariants:** N/A (no loops in these functions)


### Permission Request Algorithm

```swift
func requestAllPermissions() async -> PermissionStatus {
    // Preconditions:
    // - App is launched and services are initialized
    // - User has not been asked for permissions yet (or needs re-authorization)
    
    var status = PermissionStatus()
    
    // Step 1: Request microphone permission
    status.microphone = await audioService.requestMicrophonePermission()
    
    // Step 2: Request location permission
    status.location = await locationService.requestLocationPermission()
    
    // Step 3: Request HealthKit permission
    status.healthKit = await biometricService.requestHealthKitPermission()
    
    // Step 4: Check if all permissions granted
    status.allGranted = status.microphone && status.location && status.healthKit
    
    // Postconditions:
    // - All permission requests have been presented to user
    // - PermissionStatus reflects current authorization state
    // - allGranted is true only if all three permissions are granted
    
    return status
}

struct PermissionStatus {
    var microphone: Bool = false
    var location: Bool = false
    var healthKit: Bool = false
    var allGranted: Bool = false
}
```

**Preconditions:**
- App is launched and all services are initialized
- Permission request methods are available on each service

**Postconditions:**
- All three permission requests have been presented to the user
- `PermissionStatus` object accurately reflects authorization state
- `allGranted` is true if and only if all three permissions are granted
- Returns `PermissionStatus` with current state

**Loop Invariants:** N/A (no loops in this function)


## Key Functions with Formal Specifications

### Function 1: createTelemetryHeartbeat()

```swift
func createTelemetryHeartbeat(
    promptId: UUID,
    promptText: String,
    audioFileURL: URL,
    audioDuration: TimeInterval,
    locationSnapshot: LocationSnapshot,
    biometricSnapshot: BiometricSnapshot
) throws -> TelemetryHeartbeat
```

**Preconditions:**
- `promptId` is non-null and corresponds to valid prompt (1-4)
- `promptText` is non-empty string
- `audioFileURL` points to existing audio file
- `audioDuration` is > 0 and <= 300 seconds
- `locationSnapshot` contains valid coordinates
- `biometricSnapshot` contains at least one heart rate reading

**Postconditions:**
- Returns valid `TelemetryHeartbeat` object with unique ID
- `heartbeat.timestamp` is set to current time
- `heartbeat.isSynced` is false (not yet synced)
- All input parameters are correctly assigned to heartbeat properties
- No side effects on input parameters

**Loop Invariants:** N/A


### Function 2: validateRecordingDuration()

```swift
func validateRecordingDuration(_ duration: TimeInterval) -> Bool
```

**Preconditions:**
- `duration` parameter is provided (may be any value including negative)

**Postconditions:**
- Returns `true` if and only if duration is >= 3 seconds and <= 300 seconds
- Returns `false` otherwise
- No side effects or state changes

**Loop Invariants:** N/A

### Function 3: aggregateBiometricReadings()

```swift
func aggregateBiometricReadings(_ readings: [BiometricReading]) -> BiometricSnapshot
```

**Preconditions:**
- `readings` array is non-empty
- Each reading has valid heart rate value (30-220 BPM)
- Readings are ordered by timestamp

**Postconditions:**
- Returns `BiometricSnapshot` with calculated statistics
- `averageHeartRate` equals mean of all heart rate values
- `minHeartRate` equals minimum heart rate in readings
- `maxHeartRate` equals maximum heart rate in readings
- `recordingDuration` equals time span from first to last reading
- No mutations to input array

**Loop Invariants:**
- During calculation: running sum of heart rates remains accurate
- During min/max search: current min/max values are correct for processed readings


### Function 4: calculateLocationDistance()

```swift
func calculateLocationDistance(from start: CLLocation, to end: CLLocation) -> Double
```

**Preconditions:**
- `start` and `end` are valid CLLocation objects
- Coordinates are within valid ranges (lat: -90 to 90, long: -180 to 180)

**Postconditions:**
- Returns distance in meters between two locations
- Distance is >= 0
- Uses haversine formula for accuracy
- No side effects on input parameters

**Loop Invariants:** N/A

### Function 5: saveAudioFile()

```swift
func saveAudioFile(from temporaryURL: URL, for heartbeatId: UUID) async throws -> URL
```

**Preconditions:**
- `temporaryURL` points to valid audio file
- `heartbeatId` is unique UUID
- Documents directory is accessible
- Sufficient storage space available

**Postconditions:**
- Audio file is copied to permanent location
- Returns permanent URL in format: `documents/heartbeats/{heartbeatId}/audio.m4a`
- Temporary file remains unchanged
- If file already exists at destination, throws error
- Permanent file has same content as temporary file

**Loop Invariants:** N/A


## Example Usage

### Example 1: Complete Recording Flow

```swift
// Initialize services
let audioService = AudioCaptureService()
let locationService = LocationService()
let biometricService = BiometricService()
let recordingManager = RecordingManager(
    audioService: audioService,
    locationService: locationService,
    biometricService: biometricService
)

// Request permissions on app launch
let permissionStatus = await recordingManager.requestAllPermissions()
guard permissionStatus.allGranted else {
    showPermissionError()
    return
}

// User taps record button on Screen 1
let promptId = AppConfiguration.prompts[0].id
do {
    try await recordingManager.startRecording(for: promptId)
    
    // Recording in progress...
    // UI shows pulsing animation, heart rate, duration
    
    // User taps stop button after 30 seconds
    let heartbeat = try await recordingManager.stopRecording()
    
    // Navigate to next screen
    navigationController.navigateToNext()
    
} catch RecordingError.recordingTooShort {
    showError("Recording must be at least 3 seconds")
} catch {
    showError("Recording failed: \(error.localizedDescription)")
}
```


### Example 2: UI Implementation with Beehiiv Styling

```swift
struct PromptScreenView: View {
    let prompt: PromptScreen
    @StateObject var recordingManager: RecordingManager
    @State private var isRecording = false
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            // Prompt text - Beehiiv inspired typography
            Text(prompt.promptText)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .foregroundColor(.white)
                .padding(.horizontal, 20)
            
            // Heart rate display during recording
            if isRecording {
                VStack(spacing: 8) {
                    Text("\(Int(recordingManager.currentHeartRate))")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(AppConfiguration.primaryColor)
                    
                    Text("BPM")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .transition(.scale.combined(with: .opacity))
            }
            
            Spacer()
            
            // Recording button - Orange accent
            Button(action: {
                Task {
                    if isRecording {
                        let heartbeat = try await recordingManager.stopRecording()
                        isRecording = false
                        // Handle completion
                    } else {
                        try await recordingManager.startRecording(for: prompt.id)
                        isRecording = true
                    }
                }
            }) {
                ZStack {
                    Circle()
                        .fill(AppConfiguration.primaryColor)
                        .frame(width: 80, height: 80)
                        .scaleEffect(isRecording ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: isRecording)
                    
                    Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            // Duration display
            if isRecording {
                Text(formatDuration(recordingManager.recordingDuration))
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(Color.black)
    }
    
    func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
```


### Example 3: Storage and Retrieval

```swift
// Save heartbeat after recording
let storageManager = StorageManager()
try await storageManager.save(heartbeat)

// Fetch heartbeat for specific prompt
if let savedHeartbeat = try await storageManager.fetch(promptId: prompt.id) {
    // Display saved heartbeat in UI
    playAudio(from: savedHeartbeat.audioFileURL)
    showLocation(savedHeartbeat.locationSnapshot)
    showBiometrics(savedHeartbeat.biometricSnapshot)
}

// Fetch all heartbeats for profile view
let allHeartbeats = try await storageManager.fetchAll()
let completedPrompts = allHeartbeats.count
let profileCompletion = Double(completedPrompts) / 4.0 * 100 // Percentage
```

### Example 4: Transforming Existing WorkoutManager

```swift
// Before: WorkoutManager for performance tracking
// After: BiometricService for telemetry capture

// Reuse existing HealthKit integration
class BiometricService: NSObject, ObservableObject {
    // Keep existing properties
    let healthStore = HKHealthStore()
    var session: HKWorkoutSession?
    var builder: HKLiveWorkoutBuilder?
    
    @Published var currentHeartRate: Double = 0
    @Published var currentHRV: Double = 0
    
    // Remove: Mac connectivity (WCSession)
    // Remove: currentEmotion (not needed for dating app)
    
    // Keep: requestAuthorization, startWorkout, stopWorkout
    // Rename: startWorkout -> startMonitoring
    // Rename: stopWorkout -> stopMonitoring
    // Add: Return BiometricSnapshot instead of void
    
    func startMonitoring() throws {
        // Reuse existing workout session logic
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .other
        // ... existing implementation
    }
    
    func stopMonitoring() -> BiometricSnapshot {
        session?.end()
        // Aggregate readings into snapshot
        return BiometricSnapshot(readings: biometricReadings)
    }
}
```


## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Recording Atomicity

For any recording session, either all three data types (audio, location, biometric) are captured successfully, or the entire recording is discarded with no partial data saved.

**Validates: Requirements 5.1, 5.2, 5.3, 12.6, 17.3**

### Property 2: Data Consistency

For any Telemetry_Heartbeat, the audio duration must match the biometric recording duration within a tolerance of 1 second.

**Validates: Requirement 5.4**

### Property 3: Location Coordinate Validity

For any LocationSnapshot, all coordinates must have latitude between -90 and 90 degrees and longitude between -180 and 180 degrees.

**Validates: Requirement 3.6**

### Property 4: Biometric Range Invariant

For any BiometricSnapshot, minHeartRate ≤ averageHeartRate ≤ maxHeartRate, and all heart rate values are between 30 and 220 BPM.

**Validates: Requirements 4.6, 4.7**

### Property 5: Prompt Uniqueness

For any user, at most one Telemetry_Heartbeat exists per promptId at any given time (recordings can be replaced but not duplicated).

**Validates: Requirements 7.3, 19.4, 20.4**

### Property 6: Recording State Exclusivity

For any time t, isRecording is true for at most one recording session at time t (concurrent recordings are prevented).

**Validates: Requirement 5.5**

### Property 7: Permission Prerequisites

For any recording attempt, if any required permission (microphone, location, or HealthKit) is denied, the recording fails immediately before capturing data.

**Validates: Requirements 2.6, 3.7, 4.8, 8.3**

### Property 8: File Persistence

For any saved Telemetry_Heartbeat, the audio file at audioFileURL exists, is readable, and is located at path `documents/heartbeats/{heartbeatId}/audio.m4a`.

**Validates: Requirements 6.5, 7.2, 20.1, 20.2**

### Property 9: Service Coordination

For any recording session, when recording starts, all three services (Audio, Location, Biometric) start concurrently, and when recording stops, all three services stop concurrently.

**Validates: Requirements 5.1, 5.2, 14.1, 17.1, 17.2**

### Property 10: Audio Format Consistency

For any audio recording, the output file uses AAC codec at 64kbps compression.

**Validates: Requirements 2.2, 15.1**

### Property 11: Location Rate Limiting

For any location tracking session, location updates are collected at maximum 1 point per second.

**Validates: Requirements 3.2, 14.3**

### Property 12: Storage Round-Trip

For any Telemetry_Heartbeat, saving it then fetching it by promptId returns an equivalent heartbeat with all data preserved.

**Validates: Requirements 7.1, 7.4**

### Property 13: Deletion Completeness

For any deleted heartbeat, both the heartbeat data and the associated audio file are completely removed from storage.

**Validates: Requirements 7.6, 15.4, 20.5**

### Property 14: Heartbeat Completeness

For any created Telemetry_Heartbeat, it contains all required fields: unique identifier, promptId, promptText, audioFileURL, audioDuration, LocationSnapshot, BiometricSnapshot, timestamp, and syncStatus initialized to false.

**Validates: Requirements 6.1, 6.2, 6.3, 6.4**

### Property 15: Duration Validation

For any Telemetry_Heartbeat, the audio duration is greater than 0 seconds and less than or equal to 300 seconds.

**Validates: Requirement 6.6**

### Property 16: Distance Non-Negativity

For any distance calculation between two coordinates, the result is greater than or equal to zero.

**Validates: Requirements 3.4, 13.4**

### Property 17: Speed Non-Negativity

For any average speed calculation from location history, the result is greater than or equal to zero.

**Validates: Requirements 3.5, 13.5**

### Property 18: Timestamp Validity

For any Telemetry_Heartbeat, the timestamp is not in the future (must be less than or equal to current time).

**Validates: Requirement 13.6**

### Property 19: Biometric Snapshot Validity

For any BiometricSnapshot creation, the readings array contains at least one heart rate reading.

**Validates: Requirement 13.3**

### Property 20: Location Snapshot Validity

For any LocationSnapshot creation, the location history contains at least one coordinate.

**Validates: Requirement 13.2**

### Property 21: Prompt Identifier Validity

For any Telemetry_Heartbeat creation, the promptId is non-null and matches one of the four configured prompts.

**Validates: Requirement 13.1**

### Property 22: Navigation State Preservation

For any navigation between screens, the recording state and saved heartbeats of previous screens are preserved unchanged.

**Validates: Requirement 11.3**

### Property 23: Completion Status Persistence

For any prompt that is re-recorded, the completion status remains true after the replacement recording is saved.

**Validates: Requirement 19.5**

### Property 24: Storage Quota Enforcement

For any save operation, if total storage for all heartbeats would exceed 100MB, the save operation fails with storage error.

**Validates: Requirement 15.2**

### Property 25: Location History Size Limit

For any location tracking session, the location history contains at most 300 coordinate points.

**Validates: Requirement 15.6**

### Property 26: File Protection Attributes

For any saved audio file, the file protection attribute is set to complete file protection for encryption at rest.

**Validates: Requirement 7.7**

### Property 27: Source File Validation

For any audio file copy operation, the source file must exist and be readable, otherwise the operation throws an error.

**Validates: Requirement 20.3**


## Error Handling

### Error Scenario 1: Permission Denied

**Condition**: User denies microphone, location, or HealthKit permission
**Response**: 
- Display permission rationale screen explaining why each permission is needed
- Provide "Open Settings" button to allow user to grant permissions
- Disable recording functionality until all permissions granted
**Recovery**: 
- Check permission status on app foreground
- Re-enable recording when permissions granted
- Show success message when ready

### Error Scenario 2: Recording Too Short

**Condition**: User stops recording before minimum duration (3 seconds)
**Response**:
- Throw `RecordingError.recordingTooShort`
- Display alert: "Recording must be at least 3 seconds"
- Discard captured data
- Reset recording state
**Recovery**:
- User can immediately start new recording
- No data is saved from failed attempt

### Error Scenario 3: Storage Full

**Condition**: Insufficient storage space to save audio file
**Response**:
- Throw `StorageError.insufficientSpace`
- Display alert: "Not enough storage space. Please free up space and try again."
- Keep recording data in memory temporarily
**Recovery**:
- Provide "Retry" option after user frees space
- Provide "Discard" option to abandon recording
- Show storage usage information

### Error Scenario 4: HealthKit Data Unavailable

**Condition**: No heart rate data collected during recording (watch not worn properly)
**Response**:
- Display warning during recording: "No heart rate detected. Ensure watch is worn snugly."
- Allow recording to continue with placeholder biometric data
- Mark heartbeat with `biometricDataQuality: .low` flag
**Recovery**:
- User can re-record the prompt with better watch fit
- Low-quality heartbeats can still be saved but flagged in UI

### Error Scenario 5: Location Services Disabled

**Condition**: Location services disabled at system level
**Response**:
- Detect during permission request
- Display specific alert: "Location Services are disabled. Enable in Settings > Privacy > Location Services"
- Provide deep link to Settings
**Recovery**:
- Monitor location authorization changes
- Automatically re-enable when location services enabled

### Error Scenario 6: Audio Recording Failure

**Condition**: Microphone hardware failure or audio session interruption
**Response**:
- Stop all recording services immediately
- Throw `RecordingError.audioCaptureFailed`
- Display alert: "Audio recording failed. Please try again."
- Discard partial recording
**Recovery**:
- Reset audio session
- User can retry recording
- Log error for diagnostics


## Testing Strategy

### Unit Testing Approach

**Key Test Cases**:

1. **RecordingManager Tests**
   - Test concurrent service startup/shutdown
   - Test recording state transitions
   - Test error propagation from services
   - Test duration validation
   - Mock all three services for isolation

2. **BiometricService Tests**
   - Test heart rate aggregation calculations
   - Test min/max/average computation
   - Test HRV data handling (optional field)
   - Test HealthKit authorization flow
   - Mock HKHealthStore for deterministic tests

3. **LocationService Tests**
   - Test location history tracking
   - Test distance calculation accuracy
   - Test coordinate validation
   - Mock CLLocationManager for controlled data

4. **AudioCaptureService Tests**
   - Test audio session configuration
   - Test file URL generation
   - Test permission handling
   - Mock AVAudioRecorder for file system isolation

5. **StorageManager Tests**
   - Test save/fetch/delete operations
   - Test file system organization
   - Test concurrent access handling
   - Use temporary directory for test isolation

6. **Data Model Tests**
   - Test TelemetryHeartbeat validation
   - Test LocationSnapshot creation from CLLocations
   - Test BiometricSnapshot aggregation
   - Test Codable conformance (encoding/decoding)

**Coverage Goals**: 80% code coverage for business logic, 100% for data validation


### Property-Based Testing Approach

**Property Test Library**: swift-check (Swift port of QuickCheck)

**Property Tests**:

1. **Biometric Aggregation Properties**
   ```swift
   property("min <= average <= max for any heart rate readings") {
       forAll { (readings: [Double]) in
           guard !readings.isEmpty else { return true }
           let snapshot = BiometricSnapshot(readings: readings.map { BiometricReading(hr: $0) })
           return snapshot.minHeartRate <= snapshot.averageHeartRate &&
                  snapshot.averageHeartRate <= snapshot.maxHeartRate
       }
   }
   ```

2. **Location Distance Properties**
   ```swift
   property("distance(A, B) == distance(B, A)") {
       forAll { (loc1: CLLocation, loc2: CLLocation) in
           let d1 = calculateDistance(from: loc1, to: loc2)
           let d2 = calculateDistance(from: loc2, to: loc1)
           return abs(d1 - d2) < 0.01 // Within 1cm tolerance
       }
   }
   
   property("distance(A, A) == 0") {
       forAll { (loc: CLLocation) in
           let distance = calculateDistance(from: loc, to: loc)
           return distance < 0.01 // Essentially zero
       }
   }
   ```

3. **Recording Duration Properties**
   ```swift
   property("valid duration is always between min and max") {
       forAll { (duration: TimeInterval) in
           let isValid = validateRecordingDuration(duration)
           if isValid {
               return duration >= 3.0 && duration <= 300.0
           } else {
               return duration < 3.0 || duration > 300.0
           }
       }
   }
   ```

4. **Heartbeat Serialization Properties**
   ```swift
   property("encode then decode produces equal heartbeat") {
       forAll { (heartbeat: TelemetryHeartbeat) in
           let encoded = try? JSONEncoder().encode(heartbeat)
           let decoded = try? JSONDecoder().decode(TelemetryHeartbeat.self, from: encoded!)
           return decoded == heartbeat
       }
   }
   ```


### Integration Testing Approach

**Integration Test Scenarios**:

1. **End-to-End Recording Flow**
   - Test complete flow from start to save
   - Use real HealthKit in simulator (with mock data)
   - Use real file system (in test directory)
   - Verify all data is correctly persisted

2. **Permission Flow Integration**
   - Test permission request sequence
   - Verify app behavior with various permission combinations
   - Test recovery when permissions granted after denial

3. **Navigation Integration**
   - Test 4-screen flow with actual recordings
   - Verify state persistence across navigation
   - Test back navigation with unsaved recordings

4. **Multi-Recording Session**
   - Test recording all 4 prompts in sequence
   - Verify each heartbeat is independently stored
   - Test profile completion calculation

5. **Error Recovery Integration**
   - Simulate various error conditions
   - Verify graceful degradation
   - Test user can recover and continue

**Test Environment**: 
- watchOS Simulator with simulated heart rate data
- Test location coordinates (San Francisco, New York, London, Tokyo)
- Mock audio files for faster test execution


## Performance Considerations

### Battery Optimization
- **Challenge**: Simultaneous audio, location, and HealthKit monitoring drains battery
- **Strategy**: 
  - Use `allowsBackgroundLocationUpdates = false` to prevent background location tracking
  - Set location accuracy to `kCLLocationAccuracyBest` only during recording
  - Stop all services immediately when recording stops
  - Use workout session for efficient HealthKit data collection
  - Limit recording to 5 minutes maximum

### Storage Management
- **Challenge**: Audio files accumulate quickly (approximately 1MB per minute)
- **Strategy**:
  - Compress audio using AAC codec at 64kbps (good quality, small size)
  - Implement storage quota (e.g., 100MB max for all heartbeats)
  - Provide "Delete Recording" option for each prompt
  - Show storage usage in settings
  - Warn user when approaching storage limit

### Memory Usage
- **Challenge**: Holding audio and location data in memory during recording
- **Strategy**:
  - Stream audio directly to file (don't buffer in memory)
  - Limit location history to 1 point per second (max 300 points)
  - Release biometric readings after aggregation
  - Use `@Published` properties sparingly to reduce SwiftUI updates

### UI Responsiveness
- **Challenge**: Recording operations must not block UI
- **Strategy**:
  - Use `async/await` for all recording operations
  - Update heart rate display at 1Hz (not every HealthKit update)
  - Debounce duration timer updates to 0.1s intervals
  - Use `.task` modifier for automatic cancellation on view disappear

### Startup Performance
- **Challenge**: Permission requests and service initialization delay app launch
- **Strategy**:
  - Lazy initialize services (only when needed)
  - Cache permission status to avoid repeated checks
  - Show splash screen during initial permission flow
  - Preload first screen while permissions are being requested


## Security Considerations

### Data Privacy
- **Concern**: Telemetry heartbeats contain sensitive personal data (location, voice, biometrics)
- **Mitigation**:
  - Store all data locally on device (no automatic cloud sync)
  - Encrypt audio files at rest using iOS Data Protection API
  - Use secure file attributes: `.completeFileProtection`
  - Never transmit data without explicit user consent
  - Implement data deletion on user request

### Location Privacy
- **Concern**: Precise location data reveals home, work, and movement patterns
- **Mitigation**:
  - Request "When In Use" location permission only (not "Always")
  - Display location accuracy in UI so user is aware
  - Provide option to blur/reduce location precision before sharing
  - Store only coordinates, not reverse-geocoded addresses
  - Allow user to delete location data while keeping audio

### Audio Privacy
- **Concern**: Voice recordings may contain identifiable information or background conversations
- **Mitigation**:
  - Show clear recording indicator (pulsing button, timer)
  - Provide playback before finalizing recording
  - Allow re-recording without penalty
  - Implement "Delete Recording" with immediate file removal
  - No automatic transcription or analysis of audio content

### Biometric Privacy
- **Concern**: Heart rate patterns can reveal health conditions
- **Mitigation**:
  - Use HealthKit's built-in privacy protections
  - Only store aggregated statistics (not raw readings)
  - Display biometric data only to device owner
  - Follow HealthKit data handling guidelines
  - Provide option to exclude biometric data from sharing

### Future Sharing Considerations
- **Concern**: When sharing/matching features are added, data must be protected
- **Mitigation**:
  - Implement end-to-end encryption for any data transmission
  - User must explicitly approve each share
  - Provide granular sharing controls (audio only, location only, etc.)
  - Implement data expiration (shared heartbeats auto-delete after 30 days)
  - Allow users to revoke shared data at any time


## Dependencies

### System Frameworks
- **HealthKit**: Heart rate and HRV monitoring (existing dependency)
- **CoreLocation**: Location tracking and distance calculations
- **AVFoundation**: Audio recording and playback
- **SwiftUI**: UI framework (existing)
- **Combine**: Reactive state management (existing via @Published)

### Third-Party Libraries (Optional)
- **swift-check**: Property-based testing (development only)
- None required for production app

### Minimum Requirements
- **watchOS**: 9.0+ (for latest HealthKit and location APIs)
- **Swift**: 5.7+ (for async/await support)
- **Xcode**: 14.0+

### Hardware Requirements
- **Apple Watch**: Series 4 or later (for heart rate sensor)
- **GPS**: Required for location tracking
- **Microphone**: Built-in watch microphone

### Permissions Required
- **Microphone**: `NSMicrophoneUsageDescription` in Info.plist
- **Location When In Use**: `NSLocationWhenInUseUsageDescription` in Info.plist
- **HealthKit**: `NSHealthShareUsageDescription` and `NSHealthUpdateUsageDescription` in Info.plist
  - Read: Heart Rate, Heart Rate Variability
  - Write: Workout sessions

### Code Reuse from Existing App
- **WorkoutManager.swift**: 
  - Reuse: HealthKit authorization, workout session management, heart rate monitoring
  - Remove: WatchConnectivity (Mac communication), emotion classification
  - Refactor: Rename to BiometricService, return BiometricSnapshot instead of publishing emotion
  
- **ContentView.swift**:
  - Reuse: Basic UI structure, button styling
  - Replace: Single screen with 4-screen navigation flow
  - Update: Color scheme to orange accent, Beehiiv-inspired typography
  
- **PerformanceLedgerWatchApp.swift**:
  - Reuse: App entry point structure
  - Update: Inject new services (RecordingManager, NavigationController)


## UI Design Specifications

### Beehiiv-Inspired Design System

**Typography**:
- **Prompt Text**: System Rounded, Bold, 24pt, White
- **Heart Rate Display**: System Rounded, Bold, 48pt, Orange (#FF9900)
- **Labels**: System, Regular, 12pt, Gray (#8E8E93)
- **Duration Timer**: System Monospaced, Medium, 16pt, Gray

**Color Palette**:
- **Primary Accent**: #FF9900 (Flyers/Amazon Orange)
- **Background**: #000000 (Pure Black for OLED efficiency)
- **Text Primary**: #FFFFFF (White)
- **Text Secondary**: #8E8E93 (iOS System Gray)
- **Recording Active**: #FF9900 with pulsing animation
- **Success**: #34C759 (iOS System Green)
- **Error**: #FF3B30 (iOS System Red)

**Component Styling**:

1. **Recording Button**:
   - Shape: Circle, 80pt diameter
   - Fill: Orange (#FF9900)
   - Icon: SF Symbol "mic.fill" (32pt) or "stop.fill" when recording
   - Animation: Scale 1.0 → 1.1 with 0.8s ease-in-out repeat when recording
   - Shadow: None (flat design)

2. **Prompt Card**:
   - Background: Transparent (text only)
   - Padding: 20pt horizontal
   - Alignment: Center
   - Max Width: Full screen width - 40pt

3. **Heart Rate Display**:
   - Transition: Scale + Opacity when appearing
   - Update Frequency: 1Hz (smooth, not jittery)
   - Fallback: Show "---" when no data

4. **Navigation Indicators**:
   - Page dots: 4 dots at bottom
   - Active: Orange (#FF9900), 8pt diameter
   - Inactive: Gray (#8E8E93), 6pt diameter
   - Spacing: 8pt between dots

5. **Completion Checkmark**:
   - Show on completed prompts
   - SF Symbol: "checkmark.circle.fill"
   - Color: Orange (#FF9900)
   - Size: 20pt
   - Position: Top-right corner of screen

### Screen Layouts

**Screen 1-4 (Prompt Screens)**:
```
┌─────────────────────┐
│                     │
│    [Checkmark]      │  ← If completed
│                     │
│                     │
│   TELL ME HOW       │
│     YOU GO          │  ← Prompt text
│                     │
│                     │
│       148           │  ← Heart rate (when recording)
│       BPM           │
│                     │
│                     │
│       (●)           │  ← Recording button
│                     │
│      01:23          │  ← Duration (when recording)
│                     │
│    ● ● ○ ○          │  ← Page indicators
└─────────────────────┘
```

**Permission Screen** (First Launch):
```
┌─────────────────────┐
│                     │
│   Telemetry Dating  │
│                     │
│   To create your    │
│   heartbeats, we    │
│   need access to:   │
│                     │
│   🎤 Microphone     │
│   📍 Location       │
│   ❤️  Health Data   │
│                     │
│   [Continue]        │  ← Orange button
│                     │
└─────────────────────┘
```

### Animations

1. **Screen Transitions**: Horizontal slide, 0.3s ease-in-out
2. **Recording Start**: Button scale up + heart rate fade in
3. **Recording Stop**: Button scale down + heart rate fade out
4. **Recording Active**: Continuous pulse (1.0 → 1.1 scale)
5. **Completion**: Checkmark scale + bounce effect


## Transformation Roadmap

### Phase 1: Core Infrastructure (Week 1)
1. Create new data models (TelemetryHeartbeat, LocationSnapshot, BiometricSnapshot)
2. Refactor WorkoutManager → BiometricService
3. Implement AudioCaptureService
4. Implement LocationService
5. Create RecordingManager to orchestrate services
6. Set up StorageManager with file system structure

### Phase 2: UI Transformation (Week 2)
1. Create NavigationController for 4-screen flow
2. Design PromptScreenView with Beehiiv styling
3. Implement orange color scheme throughout
4. Add recording button with pulsing animation
5. Create permission request flow
6. Add page indicators and navigation gestures

### Phase 3: Recording Flow (Week 3)
1. Integrate all three services in RecordingManager
2. Implement concurrent start/stop logic
3. Add real-time heart rate display
4. Add duration timer
5. Implement error handling for all scenarios
6. Add recording validation (min/max duration)

### Phase 4: Data Persistence (Week 4)
1. Implement save/fetch/delete in StorageManager
2. Add audio file management
3. Create completion tracking per prompt
4. Add playback functionality for saved heartbeats
5. Implement data cleanup and lifecycle management

### Phase 5: Polish & Testing (Week 5)
1. Add all animations and transitions
2. Implement comprehensive error messages
3. Add haptic feedback for key interactions
4. Write unit tests for all components
5. Write property-based tests
6. Conduct integration testing
7. Performance optimization (battery, storage, memory)

### Phase 6: Future Enhancements (Post-Launch)
1. Cloud sync for heartbeats
2. Matching algorithm based on telemetry similarity
3. Profile view showing all 4 heartbeats
4. Sharing functionality with privacy controls
5. Analytics dashboard (heart rate patterns, location diversity)
6. Social features (view other profiles, send connection requests)

### Code Removal Checklist
- ✓ Remove WCSession and Mac connectivity code
- ✓ Remove `currentEmotion` property and emotion classification
- ✓ Remove `sendDataToMac()` method
- ✓ Remove WCSessionDelegate methods
- ✓ Remove single-screen performance display UI
- ✓ Update app name from "PerformanceLedger" to "StepByStep Dating"
- ✓ Remove workout-specific terminology from UI

### Code Retention Checklist
- ✓ Keep HealthKit authorization flow
- ✓ Keep HKWorkoutSession and HKLiveWorkoutBuilder setup
- ✓ Keep heart rate and HRV monitoring logic
- ✓ Keep HKWorkoutSessionDelegate and HKLiveWorkoutBuilderDelegate
- ✓ Keep basic SwiftUI view structure
- ✓ Keep @StateObject and @EnvironmentObject patterns

