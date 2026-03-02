import SwiftUI
import HealthKit

struct ContentView: View {
    @EnvironmentObject var workoutManager: WorkoutManager
    @State private var isRecording = false
    
    var body: some View {
        VStack(spacing: 20) {
            // Status indicator
            Circle()
                .fill(isRecording ? Color.red : Color.gray)
                .frame(width: 20, height: 20)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                )
            
            // Heart rate display
            VStack(spacing: 5) {
                Text("\(Int(workoutManager.heartRate))")
                    .font(.system(size: 50, weight: .bold, design: .rounded))
                Text("BPM")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            // HRV display
            VStack(spacing: 5) {
                Text("\(Int(workoutManager.hrv))")
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                Text("HRV (ms)")
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            
            // Current emotion (from analysis)
            if let emotion = workoutManager.currentEmotion {
                Text(emotion)
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(10)
            }
            
            // Record button
            Button(action: {
                if isRecording {
                    workoutManager.stopWorkout()
                } else {
                    workoutManager.startWorkout()
                }
                isRecording.toggle()
            }) {
                Text(isRecording ? "Stop" : "Start")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isRecording ? Color.red : Color.green)
                    .cornerRadius(10)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding()
        .onAppear {
            workoutManager.requestAuthorization()
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(WorkoutManager())
    }
}
