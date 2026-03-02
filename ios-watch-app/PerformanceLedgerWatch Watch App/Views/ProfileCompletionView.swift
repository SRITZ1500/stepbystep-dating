//
//  ProfileCompletionView.swift
//  StepByStep Dating
//
//  Displays profile completion view when all 4 prompts are recorded
//

import SwiftUI

/// View displayed when user completes all 4 prompts
/// Requirement 1.6: Display completion view when all 4 prompts are recorded
/// Requirement 19.3: Calculate and display profile completion percentage
struct ProfileCompletionView: View {
    let completionPercentage: Double
    let heartbeats: [TelemetryHeartbeat]
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            // Requirement 10.3: Pure black background
            Color.black
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // Completion checkmark
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(AppConfiguration.primaryColor)
                    .scaleEffect(1.0)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6), value: true)
                
                // Completion message
                Text("Profile Complete!")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                // Completion percentage
                Text("\(Int(completionPercentage))%")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(AppConfiguration.primaryColor)
                
                // Summary text
                Text("You've recorded all 4 prompts")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                
                Spacer()
                
                // Done button
                Button(action: {
                    onDismiss()
                }) {
                    Text("Done")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppConfiguration.primaryColor)
                        .cornerRadius(20)
                }
                .buttonStyle(PlainButtonStyle())
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    // Create sample heartbeats for preview
    let sampleHeartbeats = (1...4).map { index in
        TelemetryHeartbeat(
            promptId: UUID(),
            promptText: "Sample Prompt \(index)",
            audioFileURL: URL(fileURLWithPath: "/tmp/audio.m4a"),
            audioDuration: 30.0,
            locationSnapshot: LocationSnapshot(
                startLocation: LocationSnapshot.Coordinate(
                    latitude: 37.7749,
                    longitude: -122.4194,
                    altitude: 0,
                    timestamp: Date(),
                    horizontalAccuracy: 10
                ),
                endLocation: LocationSnapshot.Coordinate(
                    latitude: 37.7749,
                    longitude: -122.4194,
                    altitude: 0,
                    timestamp: Date(),
                    horizontalAccuracy: 10
                ),
                locationHistory: [],
                totalDistance: 0,
                averageSpeed: 0
            ),
            biometricSnapshot: BiometricSnapshot(
                averageHeartRate: 75,
                minHeartRate: 70,
                maxHeartRate: 80,
                heartRateVariability: nil,
                readings: [],
                recordingDuration: 30.0
            )
        )
    }
    
    return ProfileCompletionView(
        completionPercentage: 100.0,
        heartbeats: sampleHeartbeats,
        onDismiss: {}
    )
}
