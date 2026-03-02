import XCTest
@testable import PerformanceLedgerWatch_Watch_App

/// Unit tests for BiometricSnapshot aggregation logic
class BiometricSnapshotTests: XCTestCase {
    
    // MARK: - Test Average Heart Rate Calculation
    
    func testAverageHeartRateCalculation() {
        // Given: Multiple heart rate readings
        let readings = [
            BiometricReading(timestamp: Date(), heartRate: 60.0),
            BiometricReading(timestamp: Date().addingTimeInterval(1), heartRate: 80.0),
            BiometricReading(timestamp: Date().addingTimeInterval(2), heartRate: 70.0)
        ]
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: Average should be calculated correctly
        XCTAssertEqual(snapshot.averageHeartRate, 70.0, accuracy: 0.01)
    }
    
    // MARK: - Test Min/Max Heart Rate Identification
    
    func testMinMaxHeartRateIdentification() {
        // Given: Multiple heart rate readings with clear min and max
        let readings = [
            BiometricReading(timestamp: Date(), heartRate: 75.0),
            BiometricReading(timestamp: Date().addingTimeInterval(1), heartRate: 120.0),
            BiometricReading(timestamp: Date().addingTimeInterval(2), heartRate: 55.0),
            BiometricReading(timestamp: Date().addingTimeInterval(3), heartRate: 90.0)
        ]
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: Min and max should be identified correctly
        XCTAssertEqual(snapshot.minHeartRate, 55.0)
        XCTAssertEqual(snapshot.maxHeartRate, 120.0)
    }
    
    // MARK: - Test HRV Data Inclusion
    
    func testHRVDataIncludedWhenAvailable() {
        // Given: Readings with HRV data
        let readings = [
            BiometricReading(timestamp: Date(), heartRate: 70.0, hrv: 50.0),
            BiometricReading(timestamp: Date().addingTimeInterval(1), heartRate: 75.0, hrv: 60.0),
            BiometricReading(timestamp: Date().addingTimeInterval(2), heartRate: 80.0, hrv: 55.0)
        ]
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: HRV should be averaged and included
        XCTAssertNotNil(snapshot.heartRateVariability)
        XCTAssertEqual(snapshot.heartRateVariability!, 55.0, accuracy: 0.01)
    }
    
    func testHRVDataNilWhenNotAvailable() {
        // Given: Readings without HRV data
        let readings = [
            BiometricReading(timestamp: Date(), heartRate: 70.0),
            BiometricReading(timestamp: Date().addingTimeInterval(1), heartRate: 75.0),
            BiometricReading(timestamp: Date().addingTimeInterval(2), heartRate: 80.0)
        ]
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: HRV should be nil
        XCTAssertNil(snapshot.heartRateVariability)
    }
    
    // MARK: - Test Recording Duration Calculation
    
    func testRecordingDurationCalculation() {
        // Given: Readings spanning 10 seconds
        let startTime = Date()
        let readings = [
            BiometricReading(timestamp: startTime, heartRate: 70.0),
            BiometricReading(timestamp: startTime.addingTimeInterval(5), heartRate: 75.0),
            BiometricReading(timestamp: startTime.addingTimeInterval(10), heartRate: 80.0)
        ]
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: Duration should be 10 seconds
        XCTAssertEqual(snapshot.recordingDuration, 10.0, accuracy: 0.01)
    }
    
    // MARK: - Test Empty Readings Handling
    
    func testEmptyReadingsHandling() {
        // Given: Empty readings array
        let readings: [BiometricReading] = []
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: Should return default values
        XCTAssertEqual(snapshot.averageHeartRate, 0.0)
        XCTAssertEqual(snapshot.minHeartRate, 0.0)
        XCTAssertEqual(snapshot.maxHeartRate, 0.0)
        XCTAssertNil(snapshot.heartRateVariability)
        XCTAssertEqual(snapshot.recordingDuration, 0.0)
        XCTAssertTrue(snapshot.readings.isEmpty)
    }
    
    // MARK: - Test Single Reading
    
    func testSingleReading() {
        // Given: Single reading
        let reading = BiometricReading(timestamp: Date(), heartRate: 75.0, hrv: 50.0)
        let readings = [reading]
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: All statistics should equal the single value
        XCTAssertEqual(snapshot.averageHeartRate, 75.0)
        XCTAssertEqual(snapshot.minHeartRate, 75.0)
        XCTAssertEqual(snapshot.maxHeartRate, 75.0)
        XCTAssertEqual(snapshot.heartRateVariability!, 50.0)
        XCTAssertEqual(snapshot.recordingDuration, 0.0) // Same timestamp
    }
    
    // MARK: - Test Biometric Range Invariant (Property 4)
    
    func testBiometricRangeInvariant() {
        // Given: Various heart rate readings
        let readings = [
            BiometricReading(timestamp: Date(), heartRate: 65.0),
            BiometricReading(timestamp: Date().addingTimeInterval(1), heartRate: 85.0),
            BiometricReading(timestamp: Date().addingTimeInterval(2), heartRate: 75.0),
            BiometricReading(timestamp: Date().addingTimeInterval(3), heartRate: 95.0)
        ]
        
        // When: Creating a BiometricSnapshot
        let snapshot = BiometricSnapshot(readings: readings)
        
        // Then: min <= avg <= max invariant should hold
        XCTAssertLessThanOrEqual(snapshot.minHeartRate, snapshot.averageHeartRate)
        XCTAssertLessThanOrEqual(snapshot.averageHeartRate, snapshot.maxHeartRate)
        
        // And: All values should be in physiological range (30-220 BPM)
        XCTAssertGreaterThanOrEqual(snapshot.minHeartRate, 30.0)
        XCTAssertLessThanOrEqual(snapshot.maxHeartRate, 220.0)
    }
}
