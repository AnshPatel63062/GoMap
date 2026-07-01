//
//  Trail.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import Foundation
import SwiftData
import CoreLocation

/// Represents a recorded trail with coordinates, timing, and duration.
@Model
final class Trail {
    @Attribute(.unique) var id: UUID
    var title: String
    var date: Date
    var duration: TimeInterval
    var coordinatesData: Data
    
    /// Decoded coordinates from the stored JSON data
    @Transient private(set) var coordinates: [CLLocationCoordinate2D] = []
    
    init(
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
        self.coordinates = decodeCoordinates(from: coordinatesData)
    }
    
    /// Encodes a set of coordinates into JSON Data for storage.
    static func encodeCoordinates(_ coords: [CLLocationCoordinate2D]) -> Data {
        let encodable = coords.map { ["latitude": $0.latitude, "longitude": $0.longitude] }
        return (try? JSONSerialization.data(withJSONObject: encodable)) ?? Data()
    }
    
    /// Decodes stored JSON Data back into coordinates.
    private func decodeCoordinates(from data: Data) -> [CLLocationCoordinate2D] {
        guard let jsonArray = try? JSONSerialization.jsonObject(with: data) as? [[String: Double]] else {
            return []
        }
        return jsonArray.compactMap { dict in
            guard let lat = dict["latitude"], let lon = dict["longitude"] else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
    }
    
    /// Updates the coordinates and re-encodes to storage.
    func updateCoordinates(_ newCoordinates: [CLLocationCoordinate2D]) {
        self.coordinates = newCoordinates
        self.coordinatesData = Self.encodeCoordinates(newCoordinates)
    }
    
    /// Calculates the total distance traveled in kilometers.
    var distanceInKilometers: Double {
        guard coordinates.count > 1 else { return 0 }
        var total: CLLocationDistance = 0
        for i in 0..<coordinates.count - 1 {
            let loc1 = CLLocation(latitude: coordinates[i].latitude, longitude: coordinates[i].longitude)
            let loc2 = CLLocation(latitude: coordinates[i + 1].latitude, longitude: coordinates[i + 1].longitude)
            total += loc1.distance(from: loc2)
        }
        return total / 1000
    }
}
