//
//  MainView.swift
//  StepByStep Dating
//
//  Main view that handles permission flow and navigation to prompt screens
//

import SwiftUI
import AVFoundation
import CoreLocation
import WatchKit

/// Main view that orchestrates permission requests and app navigation
struct MainView: View {
    @StateObject private var navigationController: NavigationController
    @StateObject private var recordingManager: RecordingManager
    @StateObject private var permissionViewModel: PermissionRequestViewModel
    
    @State private var showPermissionScreen = false
    @State private var hasCheckedPermissions = false
    @State private var showCompletionView = false
    @State private var hasLoadedCompletionStatus = false
    
    // Services (injected from app entry point)
    private let audioService: AudioCaptureService
    private let locationService: LocationService
    private let biometricService: BiometricService
    private let storageManager: StorageManager
    
    /// Initialize MainView with injected dependencies
    /// Requirement 17.2: All dependencies are created at app level and injected
    init(
        audioService: AudioCaptureService,
        locationService: LocationService,
        biometricService: BiometricService,
        recordingManager: RecordingManager,
        storageManager: StorageManager,
        navigationController: NavigationController
    ) {
        // Store injected services
        self.audioService = audioService
        self.locationService = locationService
        self.biometricService = biometricService
        self.storageManager = storageManager
        
        // Wrap managers as StateObjects
        _recordingManager = StateObject(wrappedValue: recordingManager)
        _navigationController = StateObject(wrappedValue: navigationController)
        
        // Initialize permission view model with injected services
        _permissionViewModel = StateObject(wrappedValue: PermissionRequestViewModel(
            audioService: audioService,
            locationService: locationService,
            biometricService: biometricService
        ))
    }
    
    var body: some View {
        ZStack {
            // Main content - prompt screens
            if hasCheckedPermissions && permissionViewModel.permissionStatus.allGranted {
                if showCompletionView {
                    // Requirement 1.6: Display completion view when all 4 prompts are recorded
                    ProfileCompletionView(
                        completionPercentage: navigationController.getProfileCompletionPercentage(),
                        heartbeats: navigationController.screens.compactMap { $0.associatedHeartbeat },
                        onDismiss: {
                            showCompletionView = false
                        }
                    )
                } else {
                    TabView(selection: $navigationController.currentScreenIndex) {
                        ForEach(Array(navigationController.screens.enumerated()), id: \.element.id) { index, screen in
                            PromptScreenView(
                                prompt: screen,
                                currentScreenIndex: index,
                                totalScreens: navigationController.screens.count,
                                recordingManager: recordingManager,
                                storageManager: storageManager,
                                onRecordingCompleted: { heartbeat, screenIndex in
                                    handleRecordingCompleted(heartbeat: heartbeat, screenIndex: screenIndex)
                                },
                                onSwipeLeftOnLastScreen: {
                                    // Requirement 11.5: Show completion view when swiping left on Screen 4
                                    if navigationController.isProfileComplete() {
                                        showCompletionView = true
                                    }
                                }
                            )
                            .environmentObject(permissionViewModel)
                            .tag(index)
                        }
                    }
                    .tabViewStyle(.page)
                    .indexViewStyle(.page(backgroundDisplayMode: .never))
                    // Requirement 1.4: Animate transitions with 0.3s horizontal slide
                    // Note: TabView with .page style already provides horizontal slide animation
                    // The default animation duration is approximately 0.3s
                }
            } else if hasCheckedPermissions {
                // Permissions not granted - show permission screen
                PermissionRequestView(
                    viewModel: permissionViewModel,
                    isPresented: $showPermissionScreen
                )
            } else {
                // Loading state while checking permissions
                Color.black
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            checkPermissionsOnLaunch()
            loadCompletionStatus()
        }
        .onChange(of: permissionViewModel.permissionStatus.allGranted) { allGranted in
            if allGranted {
                showPermissionScreen = false
                // Load completion status when permissions are granted
                if !hasLoadedCompletionStatus {
                    loadCompletionStatus()
                }
            }
        }
        // Requirement 8.5: Check permission status when app returns to foreground
        .onReceive(NotificationCenter.default.publisher(for: WKExtension.applicationWillEnterForegroundNotification)) { _ in
            checkPermissionsOnForeground()
        }
    }
    
    // MARK: - Private Methods
    
    /// Check permission status on app launch
    /// Requirement 8.1: Request permissions on first launch
    /// Requirement 8.5: Check permission status when app returns to foreground
    private func checkPermissionsOnLaunch() {
        Task {
            // Check current permission status
            let micStatus = await checkMicrophonePermission()
            let locationStatus = await checkLocationPermission()
            let healthKitStatus = await checkHealthKitPermission()
            
            await MainActor.run {
                permissionViewModel.permissionStatus.microphone = micStatus
                permissionViewModel.permissionStatus.location = locationStatus
                permissionViewModel.permissionStatus.healthKit = healthKitStatus
                permissionViewModel.permissionStatus.allGranted = micStatus && locationStatus && healthKitStatus
                
                hasCheckedPermissions = true
                
                // Show permission screen if not all granted
                // Requirement 8.1: Request permissions on first launch
                if !permissionViewModel.permissionStatus.allGranted {
                    showPermissionScreen = true
                }
            }
        }
    }
    
    /// Check microphone permission status
    private func checkMicrophonePermission() async -> Bool {
        let status = AVAudioSession.sharedInstance().recordPermission
        return status == .granted
    }
    
    /// Check location permission status
    private func checkLocationPermission() async -> Bool {
        let manager = CLLocationManager()
        let status = manager.authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }
    
    /// Check HealthKit permission status
    private func checkHealthKitPermission() async -> Bool {
        // HealthKit doesn't provide a way to check authorization status directly
        // We'll assume it's granted if the user has previously authorized
        // The actual check will happen when trying to start monitoring
        return true
    }
    
    /// Check permission status when app returns to foreground
    /// Requirement 8.5: Check permission status on app foreground
    /// Requirement 8.3: Disable recording functionality when any permission denied
    /// Requirement 8.4: Enable recording when all permissions granted
    private func checkPermissionsOnForeground() {
        Task {
            // Check current permission status
            let micStatus = await checkMicrophonePermission()
            let locationStatus = await checkLocationPermission()
            let healthKitStatus = await checkHealthKitPermission()
            
            await MainActor.run {
                let previousStatus = permissionViewModel.permissionStatus.allGranted
                
                permissionViewModel.permissionStatus.microphone = micStatus
                permissionViewModel.permissionStatus.location = locationStatus
                permissionViewModel.permissionStatus.healthKit = healthKitStatus
                permissionViewModel.permissionStatus.allGranted = micStatus && locationStatus && healthKitStatus
                
                // If permissions changed from granted to denied, show permission screen
                if previousStatus && !permissionViewModel.permissionStatus.allGranted {
                    showPermissionScreen = true
                }
                
                // If permissions changed from denied to granted, hide permission screen
                if !previousStatus && permissionViewModel.permissionStatus.allGranted {
                    showPermissionScreen = false
                }
            }
        }
    }
    
    /// Load completion status from storage
    /// Requirements 19.1, 19.2: Track which prompts have been completed
    private func loadCompletionStatus() {
        guard !hasLoadedCompletionStatus else { return }
        
        Task {
            do {
                // Fetch all saved heartbeats
                let heartbeats = try await storageManager.fetchAll()
                
                await MainActor.run {
                    // Update completion status for each screen
                    for (index, screen) in navigationController.screens.enumerated() {
                        if let heartbeat = heartbeats.first(where: { $0.promptId == screen.id }) {
                            navigationController.markScreenCompleted(at: index, with: heartbeat)
                        }
                    }
                    
                    hasLoadedCompletionStatus = true
                }
            } catch {
                print("Failed to load completion status: \(error)")
                await MainActor.run {
                    hasLoadedCompletionStatus = true
                }
            }
        }
    }
    
    /// Handle recording completion
    /// Requirements 19.1, 19.4, 19.5: Track completion, allow re-recording, maintain status
    private func handleRecordingCompleted(heartbeat: TelemetryHeartbeat, screenIndex: Int) {
        // Requirement 19.1, 19.5: Mark screen as completed (maintains status on re-recording)
        navigationController.markScreenCompleted(at: screenIndex, with: heartbeat)
        
        // Requirement 1.6: Check if all prompts are completed and show completion view
        if navigationController.isProfileComplete() {
            showCompletionView = true
        }
    }
}

// MARK: - Preview

struct MainView_Previews: PreviewProvider {
    static var previews: some View {
        // Create preview dependencies
        let audioService = AudioCaptureService()
        let locationService = LocationService()
        let biometricService = BiometricService()
        let storageManager = StorageManager()
        let recordingManager = RecordingManager(
            audioService: audioService,
            locationService: locationService,
            biometricService: biometricService
        )
        let navigationController = NavigationController()
        
        return MainView(
            audioService: audioService,
            locationService: locationService,
            biometricService: biometricService,
            recordingManager: recordingManager,
            storageManager: storageManager,
            navigationController: navigationController
        )
    }
}
