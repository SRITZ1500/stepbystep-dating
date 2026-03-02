//
//  LocationService.swift
//  StepByStep Dating
//
//  Location tracking service using CLLocationManager
//

import Foundation
import CoreLocation
import Combine

enum LocationServiceError: Error {
    case permissionDenied
    case notTracking
    case locationServicesDisabled
}

protocol LocationServiceProtocol {
    var currentLocation: CLLocation? { get }
    var isTracking: Bool { get }
    
    func startTracking()
    func stopTracking() -> [CLLocation]
    func requestLocationPermission() async -> Bool
}

class LocationService: NSObject, ObservableObject, LocationServiceProtocol {
    @Published var currentLocation: CLLocation?
    @Published var isTracking: Bool = false
    
    private let locationManager: CLLocationManager
    private var locationHistory: [CLLocation] = []
    private var lastLocationUpdateTime: Date?
    
    // Constants
    private let maxLocationHistorySize = 300 // Requirement 15.6
    private let minUpdateInterval: TimeInterval = 1.0 // Maximum 1 point per second (Requirement 3.2)
    
    override init() {
        locationManager = CLLocationManager()
        super.init()
        
        // Configure location manager with best accuracy (Requirement 3.1)
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.allowsBackgroundLocationUpdates = false // Battery optimization (Requirement 14.2)
        locationManager.pausesLocationUpdatesAutomatically = false
    }
    
    /// Request location permission from the user (When In Use only)
    /// - Returns: true if permission granted, false otherwise
    func requestLocationPermission() async -> Bool {
        // Check if location services are enabled at system level
        guard CLLocationManager.locationServicesEnabled() else {
            return false
        }
        
        return await withCheckedContinuation { continuation in
            // Check current authorization status
            let status = locationManager.authorizationStatus
            
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                continuation.resume(returning: true)
            case .notDetermined:
                // Store continuation to resume after permission response
                self.permissionContinuation = continuation
                // Request When In Use permission only (Requirement 8.1)
                locationManager.requestWhenInUseAuthorization()
            case .denied, .restricted:
                continuation.resume(returning: false)
            @unknown default:
                continuation.resume(returning: false)
            }
        }
    }
    
    /// Start tracking location updates
    /// Collects location updates at maximum 1 point per second (Requirement 3.2)
    func startTracking() {
        guard !isTracking else { return }
        
        // Clear previous location history
        locationHistory.removeAll()
        lastLocationUpdateTime = nil
        
        isTracking = true
        locationManager.startUpdatingLocation()
    }
    
    /// Stop tracking location updates and return location history
    /// - Returns: Array of CLLocation objects collected during tracking
    func stopTracking() -> [CLLocation] {
        guard isTracking else { return [] }
        
        isTracking = false
        locationManager.stopUpdatingLocation()
        
        // Return copy of location history
        let history = locationHistory
        
        // Clear location history for next session
        locationHistory.removeAll()
        lastLocationUpdateTime = nil
        
        return history
    }
    
    // Store continuation for permission request
    private var permissionContinuation: CheckedContinuation<Bool, Never>?
}

// MARK: - CLLocationManagerDelegate
extension LocationService: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard isTracking else { return }
        
        // Process each location update
        for location in locations {
            // Rate limiting: maximum 1 point per second (Requirement 3.2, 14.3)
            if let lastUpdate = lastLocationUpdateTime {
                let timeSinceLastUpdate = location.timestamp.timeIntervalSince(lastUpdate)
                guard timeSinceLastUpdate >= minUpdateInterval else {
                    continue // Skip this update
                }
            }
            
            // Validate coordinates are within valid ranges (Requirement 3.6)
            let latitude = location.coordinate.latitude
            let longitude = location.coordinate.longitude
            guard latitude >= -90 && latitude <= 90 &&
                  longitude >= -180 && longitude <= 180 else {
                continue // Skip invalid coordinates
            }
            
            // Add to location history
            locationHistory.append(location)
            currentLocation = location
            lastLocationUpdateTime = location.timestamp
            
            // Enforce maximum location history size (Requirement 15.6)
            if locationHistory.count > maxLocationHistorySize {
                locationHistory.removeFirst()
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Handle location errors
        print("Location error: \(error.localizedDescription)")
        
        // If location services are disabled, stop tracking
        if let clError = error as? CLError {
            if clError.code == .denied {
                isTracking = false
                locationManager.stopUpdatingLocation()
            }
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // Handle authorization changes
        let status = manager.authorizationStatus
        
        // Resume permission continuation if waiting
        if let continuation = permissionContinuation {
            permissionContinuation = nil
            
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                continuation.resume(returning: true)
            case .denied, .restricted:
                continuation.resume(returning: false)
            case .notDetermined:
                // Still waiting for user response
                break
            @unknown default:
                continuation.resume(returning: false)
            }
        }
    }
}
