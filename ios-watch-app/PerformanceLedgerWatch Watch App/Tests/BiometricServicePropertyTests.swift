//
//  BiometricServicePropertyTests.swift
//  StepByStep Dating
//
//  Property-based tests for BiometricService
//

import XCTest
@testable import PerformanceLedgerWatch_Watch_App

/// Property-based tests for BiometricService validation and correctness
final class BiometricServicePropertyTests: XCTestCase {
    
    // MARK: - Test Configuration
    
    /// Number of random test cases to generate for each property test
    private let propertyTestIterations = 100
    
    // MARK: - Property 4: Biometric Range Invariant
    // **Validates: Requirements 4.6, 4.7**
    
    func testProperty4_BiometricRangeInvariant_MinAvgMaxOrdering() {
        // Property: For any BiometricSnapshot, minHeartRate <= averageHeartRate <= maxHeartRate
        
        for _ in 0..<propertyTestIterations {
            // Generate random valid heart rate readings
            let snapshot = generateRandomBiometricSnapshot()
            
            // Skip empty snapshots (edge case handled separately)
            guard !snapshot.readings.isEmpty else { continue }
            
            // Assert min <= avg <= max invariant
            XCTAssertLessThanOrEqual(
                snapshot.minHeartRate,
                snapshot.averageHeartRate,
                "Min heart rate (\(snapshot.minHeartRate)) must be <= average heart rate (\(snapshot.averageHeartRate))"
            )
            
            XCTAssertLessThanOrEqual(
                snapshot.averageHeartRate,
                snapshot.maxHeartRate,
                "Average heart rate (\(snapshot.averageHeartRate)) must be <= max heart rate (\(snapshot.maxHeartRate))"
            )
        }
    }
    
    func testProperty4_BiometricRangeInvariant_PhysiologicalRange() {
        // Property: All heart rate values are between 30 and 220 BPM (physiological range)
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomBiometricSnapshot()
            
            // Skip empty snapshots
            guard !snapshot.readings.isEmpty else { continue }
            
            // Assert all values are within physiological range
            XCTAssertGreaterThanOrEqual(
                snapshot.minHeartRate,
                30.0,
                "Min heart rate must be >= 30 BPM (physiological minimum)"
            )
            
            XCTAssertLessThanOrEqual(
                snapshot.maxHeartRate,
                220.0,
                "Max heart rate must be <= 220 BPM (physiological maximum)"
            )
            
            XCTAssertGreaterThanOrEqual(
                snapshot.averageHeartRate,
                30.0,
                "Average heart rate must be >= 30 BPM"
            )
            
            XCTAssertLessThanOrEqual(
                snapshot.averageHeartRate,
                220.0,
                "Average heart rate must be <= 220 BPM"
            )
            
            // Also verify all individual readings are in range
            for reading in snapshot.readings {
                XCTAssertGreaterThanOrEqual(
                    reading.heartRate,
                    30.0,
                    "Individual heart rate reading must be >= 30 BPM"
                )
                
                XCTAssertLessThanOrEqual(
                    reading.heartRate,
                    220.0,
                    "Individual heart rate reading must be <= 220 BPM"
                )
            }
        }
    }
    
    func testProperty4_BiometricRangeInvariant_BoundaryValues() {
        // Test boundary values for heart rate range
        let boundaryHeartRates: [[Double]] = [
            [30.0],                    // Minimum valid
            [220.0],                   // Maximum valid
            [30.0, 220.0],            // Min and max
            [30.0, 125.0, 220.0],     // Min, mid, max
            [60.0, 60.0, 60.0],       // All same (min = avg = max)
            [100.0, 100.0, 100.1],    // Nearly identical
        ]
        
        for heartRates in boundaryHeartRates {
            let readings = heartRates.enumerated().map { index, hr in
                BiometricReading(
                    timestamp: Date().addingTimeInterval(Double(index)),
                    heartRate: hr
                )
            }
            
            let snapshot = BiometricSnapshot(readings: readings)
            
            // Verify invariant holds
            XCTAssertLessThanOrEqual(snapshot.minHeartRate, snapshot.averageHeartRate,
                "Boundary case: min <= avg failed for \(heartRates)")
            XCTAssertLessThanOrEqual(snapshot.averageHeartRate, snapshot.maxHeartRate,
                "Boundary case: avg <= max failed for \(heartRates)")
            
            // Verify range
            XCTAssertGreaterThanOrEqual(snapshot.minHeartRate, 30.0,
                "Boundary case: min >= 30 failed for \(heartRates)")
            XCTAssertLessThanOrEqual(snapshot.maxHeartRate, 220.0,
                "Boundary case: max <= 220 failed for \(heartRates)")
        }
    }
    
    // MARK: - Property 19: Biometric Snapshot Validity
    // **Validates: Requirement 13.3**
    
    func testProperty19_BiometricSnapshotValidity_NonEmptyReadings() {
        // Property: For any BiometricSnapshot creation, the readings array contains at least one heart rate reading
        
        for _ in 0..<propertyTestIterations {
            let snapshot = generateRandomBiometricSnapshot()
            
            XCTAssertGreaterThan(
                snapshot.readings.count,
                0,
                "BiometricSnapshot must contain at least one heart rate reading"
            )
        }
    }
    
    func testProperty19_BiometricSnapshotValidity_ReadingsPreserved() {
        // Property: All input readings are preserved in the snapshot
        
        for _ in 0..<propertyTestIterations {
            let readingCount = Int.random(in: 1...50)
            var readings: [BiometricReading] = []
            let startTime = Date()
            
            for i in 0..<readingCount {
                let reading = BiometricReading(
                    timestamp: startTime.addingTimeInterval(Double(i)),
                    heartRate: Double.random(in: 30...220),
                    hrv: Bool.random() ? Double.random(in: 0...200) : nil
                )
                readings.append(reading)
            }
            
            let snapshot = BiometricSnapshot(readings: readings)
            
            // Verify all readings are preserved
            XCTAssertEqual(
                snapshot.readings.count,
                readingCount,
                "Snapshot must preserve all input readings"
            )
            
            // Verify readings are in the same order
            for (index, reading) in readings.enumerated() {
                XCTAssertEqual(
                    snapshot.readings[index].heartRate,
                    reading.heartRate,
                    accuracy: 0.001,
                    "Reading at index \(index) must be preserved"
                )
            }
        }
    }
    
    func testProperty19_BiometricSnapshotValidity_SingleReading() {
        // Edge case: Snapshot with exactly one reading
        
        for _ in 0..<propertyTestIterations {
            let heartRate = Double.random(in: 30...220)
            let reading = BiometricReading(
                timestamp: Date(),
                heartRate: heartRate,
                hrv: Bool.random() ? Double.random(in: 0...200) : nil
            )
            
            let snapshot = BiometricSnapshot(readings: [reading])
            
            // Verify snapshot is valid
            XCTAssertEqual(snapshot.readings.count, 1,
                "Single reading snapshot must have exactly 1 reading")
            
            // For single reading: min = avg = max
            XCTAssertEqual(snapshot.minHeartRate, heartRate, accuracy: 0.001,
                "Single reading: min should equal the reading")
            XCTAssertEqual(snapshot.averageHeartRate, heartRate, accuracy: 0.001,
                "Single reading: avg should equal the reading")
            XCTAssertEqual(snapshot.maxHeartRate, heartRate, accuracy: 0.001,
                "Single reading: max should equal the reading")
        }
    }
    
    // MARK: - Additional Validation Tests
    
    func testBiometricSnapshot_DurationCalculation() {
        // Property: Recording duration equals time span from first to last reading
        
        for _ in 0..<propertyTestIterations {
            let readingCount = Int.random(in: 2...30)
            let startTime = Date()
            let timeInterval = Double.random(in: 1.0...10.0)
            
            var readings: [BiometricReading] = []
            for i in 0..<readingCount {
                let reading = BiometricReading(
                    timestamp: startTime.addingTimeInterval(Double(i) * timeInterval),
                    heartRate: Double.random(in: 60...180)
                )
                readings.append(reading)
            }
            
            let snapshot = BiometricSnapshot(readings: readings)
            
            let expectedDuration = Double(readingCount - 1) * timeInterval
            XCTAssertEqual(
                snapshot.recordingDuration,
                expectedDuration,
                accuracy: 0.1,
                "Recording duration must equal time span from first to last reading"
            )
        }
    }
    
    func testBiometricSnapshot_HRVHandling() {
        // Property: HRV is correctly averaged when present, nil when absent
        
        // Test case 1: All readings have HRV
        for _ in 0..<20 {
            let readings = (0..<10).map { i in
                BiometricReading(
                    timestamp: Date().addingTimeInterval(Double(i)),
                    heartRate: Double.random(in: 60...180),
                    hrv: Double.random(in: 20...100)
                )
            }
            
            let snapshot = BiometricSnapshot(readings: readings)
            XCTAssertNotNil(snapshot.heartRateVariability,
                "HRV should be present when all readings have HRV")
            
            // Verify HRV is within reasonable range
            if let hrv = snapshot.heartRateVariability {
                XCTAssertGreaterThanOrEqual(hrv, 0,
                    "HRV must be non-negative")
                XCTAssertLessThanOrEqual(hrv, 200,
                    "HRV must be within physiological range")
            }
        }
        
        // Test case 2: No readings have HRV
        for _ in 0..<20 {
            let readings = (0..<10).map { i in
                BiometricReading(
                    timestamp: Date().addingTimeInterval(Double(i)),
                    heartRate: Double.random(in: 60...180),
                    hrv: nil
                )
            }
            
            let snapshot = BiometricSnapshot(readings: readings)
            XCTAssertNil(snapshot.heartRateVariability,
                "HRV should be nil when no readings have HRV")
        }
    }
    
    func testBiometricSnapshot_AverageCalculation() {
        // Property: Average heart rate is correctly calculated
        
        for _ in 0..<propertyTestIterations {
            let heartRates = (0..<Int.random(in: 1...20)).map { _ in
                Double.random(in: 30...220)
            }
            
            let readings = heartRates.enumerated().map { index, hr in
                BiometricReading(
                    timestamp: Date().addingTimeInterval(Double(index)),
                    heartRate: hr
                )
            }
            
            let snapshot = BiometricSnapshot(readings: readings)
            
            // Calculate expected average
            let expectedAverage = heartRates.reduce(0.0, +) / Double(heartRates.count)
            
            XCTAssertEqual(
                snapshot.averageHeartRate,
                expectedAverage,
                accuracy: 0.01,
                "Average heart rate must be correctly calculated"
            )
        }
    }
    
    // MARK: - Helper Functions for Test Data Generation
    
    private func generateRandomBiometricSnapshot() -> BiometricSnapshot {
        // Generate 1-30 random readings with valid heart rates (30-220 BPM)
        let readingCount = Int.random(in: 1...30)
        var readings: [BiometricReading] = []
        let startTime = Date()
        
        for i in 0..<readingCount {
            let timestamp = startTime.addingTimeInterval(Double(i))
            let heartRate = Double.random(in: 30...220)
            let hrv = Bool.random() ? Double.random(in: 0...200) : nil
            
            readings.append(BiometricReading(
                timestamp: timestamp,
                heartRate: heartRate,
                hrv: hrv
            ))
        }
        
        return BiometricSnapshot(readings: readings)
    }
}
