import Foundation

/// Represents a single biometric reading captured at a specific time
struct BiometricReading: Codable, Equatable {
    let timestamp: Date
    let heartRate: Double
    let hrv: Double?
    
    init(timestamp: Date, heartRate: Double, hrv: Double? = nil) {
        self.timestamp = timestamp
        self.heartRate = heartRate
        self.hrv = hrv
    }
}

/// Aggregated biometric statistics from a recording session
struct BiometricSnapshot: Codable, Equatable {
    let averageHeartRate: Double
    let minHeartRate: Double
    let maxHeartRate: Double
    let heartRateVariability: Double?
    let readings: [BiometricReading]
    let recordingDuration: TimeInterval
    
    init(readings: [BiometricReading]) {
        guard !readings.isEmpty else {
            // Default values for empty readings
            self.averageHeartRate = 0
            self.minHeartRate = 0
            self.maxHeartRate = 0
            self.heartRateVariability = nil
            self.readings = []
            self.recordingDuration = 0
            return
        }
        
        // Calculate statistics
        let heartRates = readings.map { $0.heartRate }
        self.averageHeartRate = heartRates.reduce(0, +) / Double(heartRates.count)
        self.minHeartRate = heartRates.min() ?? 0
        self.maxHeartRate = heartRates.max() ?? 0
        
        // Calculate average HRV if available
        let hrvValues = readings.compactMap { $0.hrv }
        self.heartRateVariability = hrvValues.isEmpty ? nil : hrvValues.reduce(0, +) / Double(hrvValues.count)
        
        self.readings = readings
        
        // Calculate duration from first to last reading
        if let firstTimestamp = readings.first?.timestamp,
           let lastTimestamp = readings.last?.timestamp {
            self.recordingDuration = lastTimestamp.timeIntervalSince(firstTimestamp)
        } else {
            self.recordingDuration = 0
        }
    }
}
