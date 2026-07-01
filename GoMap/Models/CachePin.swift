//
//  CachePin.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import Foundation
import SwiftData
import CoreLocation

/// Represents a geolocation marker stored locally with optional photo attachment.
/// This is the primary model for caching points of interest.
@Model
final class CachePin {
    @Attribute(.unique) var id: UUID
    var title: String
    var notes: String
    var latitude: Double
    var longitude: Double
    var createdAt: Date
    var imageData: Data?
    
    /// Derived property to retrieve as CLLocationCoordinate2D
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        latitude: Double,
        longitude: Double,
        createdAt: Date = Date(),
        imageData: Data? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.latitude = latitude
        self.longitude = longitude
        self.createdAt = createdAt
        self.imageData = imageData
    }
}
