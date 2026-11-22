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
public final class CachePin {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var notes: String
    public var latitude: Double
    public var longitude: Double
    public var createdAt: Date
    public var imageData: Data?
    
    /// Derived property to retrieve as CLLocationCoordinate2D
    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    public init(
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
