# StepByStep Dating Watch App - Xcode Project Structure

## Project Overview
- **Project Name**: PerformanceLedger.xcodeproj
- **Product Name**: StepByStep Dating
- **Bundle ID**: com.stepbystep.dating
- **Platform**: watchOS 9.0+
- **Swift Version**: 5.0
- **Xcode Version**: 15.0+

## Project Structure

This project uses **PBXFileSystemSynchronizedRootGroup** (Xcode 15+), which means:
- All source files in `PerformanceLedgerWatch Watch App/` are automatically included
- No manual file references needed - Xcode syncs the file system automatically
- Cleaner project file with less maintenance

## Targets

### 1. StepByStep Dating Watch App (Main App Target)
**Product**: StepByStep Dating.app
**Type**: watchOS Application

**Source Directory**: `PerformanceLedgerWatch Watch App/`

All files in this directory are automatically included:
- **App Entry**: PerformanceLedgerWatchApp.swift
- **Legacy Files**: ContentView.swift, WorkoutManager.swift
- **Models/** (5 files): AppConfiguration, BiometricSnapshot, LocationSnapshot, PromptScreen, TelemetryHeartbeat
- **Services/** (6 files): AudioCaptureService, BiometricService, LocationService, NavigationController, RecordingManager, StorageManager
- **Views/** (5 files): MainView, PermissionRequestView, ProfileCompletionView, PromptScreenView, StorageInfoView
- **Tests/** (16 test files): All property-based and unit tests
- **Resources**: Assets.xcassets, Info.plist
- **Documentation/**: All markdown documentation files

### 2. StepByStep Dating Watch App Tests (Test Target)
**Product**: StepByStep Dating Watch App Tests.xctest
**Type**: Unit Test Bundle
**Dependencies**: Links against main app target

**Test Files** (automatically included from Tests/ folder):
- AudioCaptureServicePropertyTests.swift
- AudioCaptureServiceTests.swift
- BiometricServicePropertyTests.swift
- BiometricSnapshotTests.swift
- CompletionTrackingTests.swift
- DataModelPropertyTests.swift
- IntegrationTests.swift
- LocationServicePropertyTests.swift
- NavigationControllerPropertyTests.swift
- NavigationControllerTests.swift
- PermissionHandlingPropertyTests.swift
- PermissionRequestViewModelTests.swift
- RecordingManagerPropertyTests.swift
- RecordingManagerTests.swift
- StorageManagerPropertyTests.swift
- StorageManagerTests.swift

## Build Configuration
- **Debug**: Full debugging symbols, no optimization
- **Release**: Optimized for distribution
- **Code Signing**: Automatic
- **Deployment Target**: watchOS 9.0

## Opening the Project
Open the project in Xcode:
```bash
open ios-watch-app/PerformanceLedger.xcodeproj
```

## Building the Project
```bash
cd ios-watch-app
xcodebuild -project PerformanceLedger.xcodeproj \
  -scheme "StepByStep Dating Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 9 (45mm)' \
  build
```

## Running Tests
```bash
xcodebuild test \
  -project PerformanceLedger.xcodeproj \
  -scheme "StepByStep Dating Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 9 (45mm)'
```

## Adding New Files
Simply add files to the `PerformanceLedgerWatch Watch App/` directory and they will be automatically included in the build. No need to manually add them to the Xcode project.

## Project Features
✅ Modern Xcode 15+ project structure
✅ Automatic file synchronization
✅ Complete test target with all tests
✅ Proper build settings for watchOS
✅ Shared scheme for easy building
✅ Clean, maintainable project file
