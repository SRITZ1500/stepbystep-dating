# Storage Quota Management

## Overview

The StorageManager now includes comprehensive storage quota management features to track, enforce, and display storage usage for telemetry heartbeats. This ensures the app doesn't exceed the 100MB storage limit on watchOS devices.

## Features

### 1. Storage Tracking
- Automatically tracks total storage usage across all heartbeats
- Calculates size of both audio files and metadata
- Updates in real-time as heartbeats are saved or deleted

### 2. Quota Enforcement
- Enforces a 100MB maximum storage limit
- Prevents saving new heartbeats that would exceed the quota
- Accounts for replacements (doesn't double-count when replacing existing heartbeats)
- Throws `StorageError.storageQuotaExceeded` when limit would be exceeded

### 3. Storage Warnings
- Detects when storage usage approaches 80% of the quota
- Provides `isApproachingStorageLimit()` method for UI warnings
- Allows proactive user notification before hitting the limit

### 4. Storage Display
- Provides `getTotalStorageUsage()` to get current usage in bytes
- Provides `getStorageQuota()` to get the maximum quota
- Includes `StorageInfoView` component for visual display

## API Reference

### StorageManager Methods

```swift
/// Get total storage usage for all heartbeats in bytes
func getTotalStorageUsage() async throws -> Int64

/// Get the storage quota in bytes (100MB)
func getStorageQuota() -> Int64

/// Check if storage usage is approaching the limit (>80%)
func isApproachingStorageLimit() async throws -> Bool
```

### Error Handling

```swift
do {
    try await storageManager.save(heartbeat)
} catch StorageError.storageQuotaExceeded {
    // Handle quota exceeded - show error to user
    // Suggest deleting old recordings or freeing space
} catch {
    // Handle other errors
}
```

## Usage Examples

### Example 1: Check Storage Before Recording

```swift
class RecordingViewModel: ObservableObject {
    private let storageManager: StorageManager
    
    func prepareForRecording() async {
        do {
            // Check if approaching storage limit
            if try await storageManager.isApproachingStorageLimit() {
                // Show warning to user
                showStorageWarning()
            }
            
            // Check current usage
            let usage = try await storageManager.getTotalStorageUsage()
            let quota = storageManager.getStorageQuota()
            let percentUsed = Double(usage) / Double(quota) * 100
            
            print("Storage: \(percentUsed)% used")
        } catch {
            print("Failed to check storage: \(error)")
        }
    }
}
```

### Example 2: Display Storage Info in Settings

```swift
struct SettingsView: View {
    @StateObject private var storageManager: StorageManager
    
    var body: some View {
        VStack {
            Text("Settings")
                .font(.headline)
            
            // Display storage information
            StorageInfoView(storageManager: storageManager)
            
            // Other settings...
        }
    }
}
```

### Example 3: Handle Storage Quota Exceeded

```swift
func saveRecording(_ heartbeat: TelemetryHeartbeat) async {
    do {
        try await storageManager.save(heartbeat)
        showSuccess("Recording saved")
    } catch StorageError.storageQuotaExceeded {
        // Show specific error for quota exceeded
        showError(
            title: "Storage Full",
            message: "You've reached the 100MB storage limit. Please delete some recordings to free up space.",
            actions: [
                .init(title: "Manage Recordings", action: showManageRecordings),
                .init(title: "Cancel", action: {})
            ]
        )
    } catch {
        showError("Failed to save recording: \(error.localizedDescription)")
    }
}
```

### Example 4: Show Storage Warning During Recording

```swift
struct PromptScreenView: View {
    @StateObject var recordingManager: RecordingManager
    @StateObject var storageManager: StorageManager
    @State private var showStorageWarning = false
    
    var body: some View {
        VStack {
            // Recording UI...
            
            if showStorageWarning {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Storage approaching limit")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .padding(.horizontal)
            }
            
            // Record button...
        }
        .task {
            // Check storage when view appears
            if let isApproaching = try? await storageManager.isApproachingStorageLimit() {
                showStorageWarning = isApproaching
            }
        }
    }
}
```

## Storage Calculation Details

### What's Included in Storage Usage
- Audio files (`.m4a` format, AAC codec at 64kbps)
- Metadata files (`.json` format with heartbeat data)
- Directory structure overhead (minimal)

### What's NOT Included
- App binary size
- System files
- Temporary files (cleaned up automatically)

### Typical Storage Usage
- Average audio file: ~500KB per minute of recording
- Metadata file: ~1-2KB per heartbeat
- 4 complete heartbeats (5 min each): ~10MB total
- Maximum capacity: ~200 minutes of audio at 100MB limit

## Best Practices

### 1. Check Storage Proactively
```swift
// Check before starting recording
if try await storageManager.isApproachingStorageLimit() {
    // Warn user before they start recording
}
```

### 2. Provide Clear User Feedback
```swift
// Show storage usage in settings
StorageInfoView(storageManager: storageManager)

// Show warning when approaching limit
if isApproachingLimit {
    Text("Storage: 85% used - Consider deleting old recordings")
}
```

### 3. Handle Quota Errors Gracefully
```swift
catch StorageError.storageQuotaExceeded {
    // Don't just show generic error
    // Provide actionable options:
    // - Delete old recordings
    // - View storage usage
    // - Cancel operation
}
```

### 4. Allow Users to Manage Storage
```swift
// Provide a way to view and delete recordings
struct ManageRecordingsView: View {
    @StateObject var storageManager: StorageManager
    
    var body: some View {
        List {
            ForEach(heartbeats) { heartbeat in
                HeartbeatRow(heartbeat: heartbeat) {
                    // Delete button
                    try await storageManager.delete(heartbeat.id)
                }
            }
        }
    }
}
```

## Testing

### Unit Tests
The following tests validate storage quota management:

- `testGetStorageQuotaReturns100MB` - Verifies quota is 100MB
- `testGetTotalStorageUsageReturnsZeroWhenEmpty` - Verifies empty state
- `testGetTotalStorageUsageCalculatesCorrectly` - Verifies calculation
- `testIsApproachingStorageLimitReturnsFalseWhenEmpty` - Verifies warning threshold
- `testStorageQuotaEnforcementThrowsErrorWhenExceeded` - Verifies enforcement
- `testStorageQuotaAllowsReplacementWithinLimit` - Verifies replacement logic
- `testDeleteReducesStorageUsage` - Verifies deletion updates usage

### Property-Based Tests
Property 24 validates storage quota enforcement across multiple scenarios:

```swift
func testProperty24_StorageQuotaEnforcement() async throws {
    // Tests quota enforcement, tracking, deletion, replacement, and warnings
}
```

## Requirements Validation

This implementation validates the following requirements:

- **Requirement 15.2**: Limit total storage for all heartbeats to 100MB maximum
- **Requirement 15.3**: Display warning when storage usage approaches limit
- **Requirement 15.5**: Display current storage usage in settings view

## Future Enhancements

Potential improvements for future versions:

1. **Automatic Cleanup**: Automatically delete oldest recordings when approaching limit
2. **Cloud Sync**: Offload old recordings to cloud storage
3. **Compression Options**: Allow users to choose audio quality/compression
4. **Per-Recording Size**: Show size of individual recordings
5. **Storage Analytics**: Show storage usage trends over time
