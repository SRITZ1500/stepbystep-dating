import Foundation
import HealthKit

/// Protocol defining the biometric monitoring service interface
protocol BiometricServiceProtocol {
    var currentHeartRate: Double { get }
    var currentHRV: Double { get }
    var isMonitoring: Bool { get }
    
    func startMonitoring() throws
    func stopMonitoring() -> BiometricSnapshot
    func requestHealthKitPermission() async -> Bool
}

/// Service responsible for capturing heart rate and HRV data from HealthKit during recording
class BiometricService: NSObject, ObservableObject, BiometricServiceProtocol {
    // MARK: - Properties
    
    let healthStore = HKHealthStore()
    var session: HKWorkoutSession?
    var builder: HKLiveWorkoutBuilder?
    
    @Published var currentHeartRate: Double = 0
    @Published var currentHRV: Double = 0
    @Published var isMonitoring: Bool = false
    
    private var biometricReadings: [BiometricReading] = []
    private var monitoringStartTime: Date?
    
    // MARK: - Initialization
    
    override init() {
        super.init()
    }
    
    // MARK: - Public Methods
    
    /// Request HealthKit authorization for heart rate and HRV data
    func requestHealthKitPermission() async -> Bool {
        let typesToShare: Set = [
            HKQuantityType.workoutType()
        ]
        
        let typesToRead: Set = [
            HKQuantityType.quantityType(forIdentifier: .heartRate)!,
            HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!
        ]
        
        return await withCheckedContinuation { continuation in
            healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead) { success, error in
                if let error = error {
                    print("HealthKit authorization failed: \(error.localizedDescription)")
                    continuation.resume(returning: false)
                } else {
                    continuation.resume(returning: success)
                }
            }
        }
    }
    
    /// Start monitoring heart rate and HRV via HealthKit
    func startMonitoring() throws {
        guard !isMonitoring else {
            throw BiometricError.alreadyMonitoring
        }
        
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .other
        configuration.locationType = .indoor
        
        do {
            session = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            builder = session?.associatedWorkoutBuilder()
            
            builder?.dataSource = HKLiveWorkoutDataSource(
                healthStore: healthStore,
                workoutConfiguration: configuration
            )
            
            session?.delegate = self
            builder?.delegate = self
            
            // Reset readings and start time
            biometricReadings = []
            monitoringStartTime = Date()
            isMonitoring = true
            
            session?.startActivity(with: Date())
            builder?.beginCollection(withStart: Date()) { success, error in
                if let error = error {
                    print("Failed to begin collection: \(error.localizedDescription)")
                    self.isMonitoring = false
                }
            }
        } catch {
            isMonitoring = false
            throw BiometricError.failedToStart(error)
        }
    }
    
    /// Stop monitoring and return aggregated biometric snapshot
    func stopMonitoring() -> BiometricSnapshot {
        isMonitoring = false
        
        session?.end()
        builder?.endCollection(withEnd: Date()) { success, error in
            if let error = error {
                print("Failed to end collection: \(error.localizedDescription)")
            }
        }
        
        // Create and return snapshot from collected readings
        let snapshot = BiometricSnapshot(readings: biometricReadings)
        
        // Clean up
        session = nil
        builder = nil
        biometricReadings = []
        monitoringStartTime = nil
        
        return snapshot
    }
}

// MARK: - HKWorkoutSessionDelegate

extension BiometricService: HKWorkoutSessionDelegate {
    func workoutSession(_ workoutSession: HKWorkoutSession,
                       didChangeTo toState: HKWorkoutSessionState,
                       from fromState: HKWorkoutSessionState,
                       date: Date) {
        // Handle state changes if needed
    }
    
    func workoutSession(_ workoutSession: HKWorkoutSession,
                       didFailWithError error: Error) {
        print("Workout session failed: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isMonitoring = false
        }
    }
}

// MARK: - HKLiveWorkoutBuilderDelegate

extension BiometricService: HKLiveWorkoutBuilderDelegate {
    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder,
                       didCollectDataOf collectedTypes: Set<HKSampleType>) {
        for type in collectedTypes {
            guard let quantityType = type as? HKQuantityType else { continue }
            
            let statistics = workoutBuilder.statistics(for: quantityType)
            
            DispatchQueue.main.async {
                switch quantityType {
                case HKQuantityType.quantityType(forIdentifier: .heartRate):
                    let heartRateUnit = HKUnit.count().unitDivided(by: .minute())
                    if let heartRateValue = statistics?.mostRecentQuantity()?.doubleValue(for: heartRateUnit) {
                        self.currentHeartRate = heartRateValue
                        
                        // Store reading
                        let reading = BiometricReading(
                            timestamp: Date(),
                            heartRate: heartRateValue,
                            hrv: self.currentHRV > 0 ? self.currentHRV : nil
                        )
                        self.biometricReadings.append(reading)
                    }
                    
                case HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN):
                    let hrvUnit = HKUnit.secondUnit(with: .milli)
                    if let hrvValue = statistics?.mostRecentQuantity()?.doubleValue(for: hrvUnit) {
                        self.currentHRV = hrvValue
                    }
                    
                default:
                    break
                }
            }
        }
    }
    
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {
        // Handle workout events if needed
    }
}

// MARK: - Error Types

enum BiometricError: LocalizedError {
    case alreadyMonitoring
    case failedToStart(Error)
    case permissionDenied
    
    var errorDescription: String? {
        switch self {
        case .alreadyMonitoring:
            return "Biometric monitoring is already in progress"
        case .failedToStart(let error):
            return "Failed to start biometric monitoring: \(error.localizedDescription)"
        case .permissionDenied:
            return "HealthKit permission denied"
        }
    }
}
