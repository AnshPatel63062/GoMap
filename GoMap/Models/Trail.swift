//
//  Trail.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import Foundation
import SwiftData
import CoreLocation

/// Represents a recorded trail with rich telemetry (waypoints, altitude, speed, duration).
@Model
public final class Trail {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var date: Date
    public var duration: TimeInterval
    public var coordinatesData: Data
    
    public init(
        id: UUID = UUID(),
        title: String,
        date: Date = Date(),
        duration: TimeInterval = 0,
        coordinatesData: Data = Data()
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.duration = duration
        self.coordinatesData = coordinatesData
    }
    
    /// Convenience initializer using a list of rich TrailWaypoints.
    public convenience init(
        id: UUID = UUID(),
        title: String,
        date: Date = Date(),
        duration: TimeInterval = 0,
        waypoints: [TrailWaypoint]
    ) {
        let encodedData = Self.encodeWaypoints(waypoints)
        self.init(id: id, title: title, date: date, duration: duration, coordinatesData: encodedData)
    }
    
    // MARK: - Decoded Telemetry (Computed to solve the SwiftData @Transient hydration bug)
    
    /// Decoded waypoints from stored coordinates data.
    /// Being a computed property, this is reliably evaluated whenever SwiftData loads objects from SQLite.
    public var waypoints: [TrailWaypoint] {
        Self.decodeWaypoints(from: coordinatesData)
    }
    
    /// Decoded 2D coordinates for MapKit polylines and cameras.
    public var coordinates: [CLLocationCoordinate2D] {
        waypoints.map(\.coordinate)
    }
    
    // MARK: - Serialization Helpers
    
    /// Encodes TrailWaypoints to JSON Data.
    public static func encodeWaypoints(_ waypoints: [TrailWaypoint]) -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return (try? encoder.encode(waypoints)) ?? Data()
    }
    
    /// Encodes legacy CLLocationCoordinate2D array into JSON Data.
    public static func encodeCoordinates(_ coords: [CLLocationCoordinate2D]) -> Data {
        let waypoints = coords.map { TrailWaypoint(latitude: $0.latitude, longitude: $0.longitude) }
        return encodeWaypoints(waypoints)
    }
    
    /// Decodes waypoints from JSON data with fallback support for legacy coordinate format.
    public static func decodeWaypoints(from data: Data) -> [TrailWaypoint] {
        guard !data.isEmpty else { return [] }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        // Try decoding modern TrailWaypoint array
        if let waypoints = try? decoder.decode([TrailWaypoint].self, from: data) {
            return waypoints
        }
        
        // Fallback: decode legacy dictionary format [{"latitude": Double, "longitude": Double}]
        if let jsonArray = try? JSONSerialization.jsonObject(with: data) as? [[String: Double]] {
            return jsonArray.compactMap { dict in
                guard let lat = dict["latitude"], let lon = dict["longitude"] else { return nil }
                return TrailWaypoint(latitude: lat, longitude: lon)
            }
        }
        
        return []
    }
    
    /// Updates waypoints and re-encodes data to SwiftData storage.
    func updateWaypoints(_ newWaypoints: [TrailWaypoint]) {
        self.coordinatesData = Self.encodeWaypoints(newWaypoints)
    }
    
    // MARK: - Metrics Calculations
    
    /// Calculates total distance traveled along the trail in kilometers.
    public var distanceInKilometers: Double {
        let coords = coordinates
        guard coords.count > 1 else { return 0.0 }
        
        var totalDistanceMeters: CLLocationDistance = 0
        for i in 0..<(coords.count - 1) {
            let loc1 = CLLocation(latitude: coords[i].latitude, longitude: coords[i].longitude)
            let loc2 = CLLocation(latitude: coords[i + 1].latitude, longitude: coords[i + 1].longitude)
            totalDistanceMeters += loc1.distance(from: loc2)
        }
        return totalDistanceMeters / 1000.0
    }
    
    /// Calculates total elevation gain (in meters) from altitude increases.
    public var elevationGain: Double {
        let pts = waypoints
        guard pts.count > 1 else { return 0.0 }
        
        var gain: Double = 0.0
        for i in 0..<(pts.count - 1) {
            let diff = pts[i + 1].altitude - pts[i].altitude
            if diff > 0.5 { // Filter micro-jitter threshold
                gain += diff
            }
        }
        return gain
    }
    
    /// Calculates total elevation loss (in meters).
    public var elevationLoss: Double {
        let pts = waypoints
        guard pts.count > 1 else { return 0.0 }
        
        var loss: Double = 0.0
        for i in 0..<(pts.count - 1) {
            let diff = pts[i].altitude - pts[i + 1].altitude
            if diff > 0.5 {
                loss += diff
            }
        }
        return loss
    }
    
    /// Minimum altitude in meters.
    public var minAltitude: Double {
        waypoints.map(\.altitude).min() ?? 0.0
    }
    
    /// Maximum altitude in meters.
    public var maxAltitude: Double {
        waypoints.map(\.altitude).max() ?? 0.0
    }
    
    /// Average speed in km/h.
    public var averageSpeedKmh: Double {
        guard duration > 0 else { return 0.0 }
        let hours = duration / 3600.0
        return distanceInKilometers / hours
    }
    
    /// Average pace formatted as "MM:SS /km".
    public var formattedPace: String {
        guard distanceInKilometers > 0.05, duration > 0 else { return "--:-- /km" }
        let paceSecondsPerKm = duration / distanceInKilometers
        let minutes = Int(paceSecondsPerKm) / 60
        let seconds = Int(paceSecondsPerKm) % 60
        return String(format: "%d:%02d /km", minutes, seconds)
    }
    
    /// Formatted duration string (e.g. "1h 14m 20s" or "24m 12s").
    public var formattedDuration: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = duration >= 3600 ? [.hour, .minute, .second] : [.minute, .second]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: duration) ?? "0s"
    }
    
    /// Formatted distance string (e.g. "4.28 km" or "850 m").
    public var formattedDistance: String {
        if distanceInKilometers >= 1.0 {
            return String(format: "%.2f km", distanceInKilometers)
        } else {
            return String(format: "%.0f m", distanceInKilometers * 1000)
        }
    }
}
