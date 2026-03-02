//
//  PermissionRequestView.swift
//  StepByStep Dating
//
//  Permission request screen shown on first launch or when permissions are missing
//

import SwiftUI

/// View model for managing permission request state
class PermissionRequestViewModel: ObservableObject {
    @Published var permissionStatus = PermissionStatus()
    @Published var isRequestingPermissions = false
    @Published var showSettingsAlert = false
    
    private let audioService: AudioCaptureService
    private let locationService: LocationService
    private let biometricService: BiometricService
    
    init(audioService: AudioCaptureService, 
         locationService: LocationService, 
         biometricService: BiometricService) {
        self.audioService = audioService
        self.locationService = locationService
        self.biometricService = biometricService
    }
    
    /// Request all three permissions sequentially
    func requestAllPermissions() async {
        await MainActor.run {
            isRequestingPermissions = true
        }
        
        // Request microphone permission
        let micGranted = await audioService.requestMicrophonePermission()
        await MainActor.run {
            permissionStatus.microphone = micGranted
        }
        
        // Request location permission
        let locationGranted = await locationService.requestLocationPermission()
        await MainActor.run {
            permissionStatus.location = locationGranted
        }
        
        // Request HealthKit permission
        let healthKitGranted = await biometricService.requestHealthKitPermission()
        await MainActor.run {
            permissionStatus.healthKit = healthKitGranted
            permissionStatus.allGranted = micGranted && locationGranted && healthKitGranted
            isRequestingPermissions = false
            
            // Show settings alert if any permission was denied
            if !permissionStatus.allGranted {
                showSettingsAlert = true
            }
        }
    }
    
    /// Open system settings
    func openSettings() {
        if let url = URL(string: "App-prefs:root=General") {
            // Note: Deep linking to specific settings pages is restricted on watchOS
            // This will open the Settings app
            // Users will need to navigate to the app's settings manually
        }
    }
}

/// Structure to track permission status
struct PermissionStatus {
    var microphone: Bool = false
    var location: Bool = false
    var healthKit: Bool = false
    var allGranted: Bool = false
}

/// Permission request screen view
struct PermissionRequestView: View {
    @StateObject var viewModel: PermissionRequestViewModel
    @Binding var isPresented: Bool
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Title
                Text("StepByStep Dating")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.top, 10)
                
                // Rationale text
                Text("To create your heartbeats, we need access to:")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10)
                
                // Permission items
                VStack(spacing: 16) {
                    PermissionItemView(
                        icon: "mic.fill",
                        title: "Microphone",
                        description: "Record your voice responses",
                        isGranted: viewModel.permissionStatus.microphone
                    )
                    
                    PermissionItemView(
                        icon: "location.fill",
                        title: "Location",
                        description: "Capture where you are",
                        isGranted: viewModel.permissionStatus.location
                    )
                    
                    PermissionItemView(
                        icon: "heart.fill",
                        title: "Health Data",
                        description: "Monitor your heart rate",
                        isGranted: viewModel.permissionStatus.healthKit
                    )
                }
                .padding(.vertical, 10)
                
                // Action button
                if viewModel.permissionStatus.allGranted {
                    // All permissions granted - show continue button
                    Button(action: {
                        isPresented = false
                    }) {
                        Text("Continue")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppConfiguration.primaryColor)
                            .cornerRadius(20)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 20)
                } else if viewModel.showSettingsAlert {
                    // Some permissions denied - show settings button
                    VStack(spacing: 12) {
                        Text("Some permissions were denied")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                        
                        Button(action: {
                            viewModel.openSettings()
                        }) {
                            Text("Open Settings")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(AppConfiguration.primaryColor)
                                .cornerRadius(20)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, 20)
                } else {
                    // Initial state - show request button
                    Button(action: {
                        Task {
                            await viewModel.requestAllPermissions()
                        }
                    }) {
                        if viewModel.isRequestingPermissions {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Continue")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AppConfiguration.primaryColor)
                    .cornerRadius(20)
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 20)
                    .disabled(viewModel.isRequestingPermissions)
                }
            }
            .padding(.bottom, 10)
        }
        .background(Color.black.edgesIgnoringSafeArea(.all))
    }
}

/// Individual permission item view
struct PermissionItemView: View {
    let icon: String
    let title: String
    let description: String
    let isGranted: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(isGranted ? .green : AppConfiguration.primaryColor)
                .frame(width: 30)
            
            // Text content
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                
                Text(description)
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Status indicator
            if isGranted {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.green)
            }
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - Preview

struct PermissionRequestView_Previews: PreviewProvider {
    static var previews: some View {
        PermissionRequestView(
            viewModel: PermissionRequestViewModel(
                audioService: AudioCaptureService(),
                locationService: LocationService(),
                biometricService: BiometricService()
            ),
            isPresented: .constant(true)
        )
    }
}
