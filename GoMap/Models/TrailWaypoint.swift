//
//  TrailWaypoint.swift
//  GoMap
//
//  Created by Ansh Patel on 23/11/26.
//

import Foundation
import CoreLocation

/// Represents a single recorded waypoint along a trail with spatial, elevation, and temporal telemetry.
public struct TrailWaypoint: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var latitude: Double
    public var longitude: Double
    public var altitude: Double // In meters above sea level
    public var speed: Double // In meters per second (negative if invalid)
    public var timestamp: Date
    
    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    public init(
        id: UUID = UUID(),
        latitude: Double,
        longitude: Double,
        altitude: Double = 0.0,
        speed: Double = -1.0,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.speed = speed
        self.timestamp = timestamp
    }
    
    public init(location: CLLocation) {
        self.id = UUID()
        self.latitude = location.coordinate.latitude
        self.longitude = location.coordinate.longitude
        self.altitude = location.altitude
        self.speed = location.speed
        self.timestamp = location.timestamp
    }
}
