# Permission Request Flow

## Overview

The permission request screen is shown on first launch or when any required permissions are missing. It requests microphone, location, and HealthKit permissions needed for the telemetry heartbeat recording functionality.

## Components

### PermissionRequestView

The main view that displays the permission request screen with:
- App title and rationale text
- Three permission items (microphone, location, health data) with icons and descriptions
- Continue button that triggers permission requests
- Settings button (shown when permissions are denied)
- Visual feedback showing which permissions are granted

### PermissionRequestViewModel

View model that manages:
- Permission request flow
- Permission status tracking
- Settings navigation
- Integration with AudioCaptureService, LocationService, and BiometricService

### MainView

Orchestrates the app flow:
- Checks permission status on launch
- Shows PermissionRequestView when permissions are missing
- Shows prompt screens when all permissions are granted
- Re-checks permissions when app returns to foreground

## Permission Flow

1. **App Launch**: MainView checks current permission status
2. **First Launch**: If permissions not granted, shows PermissionRequestView
3. **Request Permissions**: User taps "Continue", app requests all three permissions sequentially
4. **All Granted**: User proceeds to prompt screens
5. **Some Denied**: Shows "Open Settings" button with deep link
6. **Return to App**: MainView re-checks permissions and updates UI accordingly

## Integration

To use the permission flow in your app:

```swift
import SwiftUI

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
        }
    }
}
```

The MainView handles all permission logic automatically.

## Requirements Satisfied

- **Requirement 8.1**: Request microphone, location, and HealthKit permissions on first launch
- **Requirement 8.2**: Display rationale explaining why each permission is needed
- **Requirement 8.3**: Disable recording functionality when permissions denied
- **Requirement 8.4**: Enable recording functionality when all permissions granted
- **Requirement 8.5**: Check permission status when app returns to foreground
- **Requirement 8.6**: Provide "Open Settings" button with deep link when permissions denied

## Design

The permission screen follows the Beehiiv-inspired design system:
- Pure black background (#000000) for OLED optimization
- Orange accent color (#FF9900) for buttons and icons
- System Rounded font for text
- Clean, minimal layout optimized for watchOS

## Testing

Unit tests are provided in `PermissionRequestViewModelTests.swift` to verify:
- Initial state is correct
- Permission status updates properly
- All granted flag works correctly
