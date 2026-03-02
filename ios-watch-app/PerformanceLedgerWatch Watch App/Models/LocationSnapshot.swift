//
//  LocationSnapshot.swift
//  StepByStep Dating
//
//  Location data model with coordinates, distance, and speed calculations
//

import Foundation
import CoreLocation

struct LocationSnapshot: Codable, Equatable {
    let startLocation: Coordinate
    let endLocation: Coordinate
    let locationHistory: [Coordinate]
    let totalDistance: Double // meters
    let averageSpeed: Double // m/s
    
    struct Coordinate: Codable, Equatable {
        let latitude: Double
        let longitude: Double
        let altitude: Double
        let timestamp: Date
        let horizontalAccuracy: Double
    }
    
    init(locations: [CLLocation]) {
        guard !locations.isEmpty else {
            // Fallback for empty locations (should not happen in practice)
            let defaultCoord = Coordinate(
                latitude: 0,
                longitude: 0,
                altitude: 0,
                timestamp: Date(),
                horizontalAccuracy: 0
            )
            self.startLocation = defaultCoord
            self.endLocation = defaultCoord
            self.locationHistory = [defaultCoord]
            self.totalDistance = 0
            self.averageSpeed = 0
            return
        }
        
        // Convert CLLocations to Coordinates
        let coordinates = locations.map { location in
            Coordinate(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                altitude: location.altitude,
                timestamp: location.timestamp,
                horizontalAccuracy: location.horizontalAccuracy
            )
        }
        
        self.startLocation = coordinates.first!
        self.endLocation = coordinates.last!
        self.locationHistory = coordinates
        
        // Calculate total distance
        var distance: Double = 0
        for i in 0..<(locations.count - 1) {
            distance += locations[i].distance(from: locations[i + 1])
        }
        self.totalDistance = distance
        
        // Calculate average speed
        if locations.count > 1 {
            let duration = locations.last!.timestamp.timeIntervalSince(locations.first!.timestamp)
            self.averageSpeed = duration > 0 ? distance / duration : 0
        } else {
            self.averageSpeed = 0
        }
    }
}
