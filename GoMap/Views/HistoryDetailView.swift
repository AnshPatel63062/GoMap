//
//  HistoryDetailView.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import SwiftUI
import MapKit
import Charts

struct HistoryDetailView: View {
    let trail: Trail
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Mini Map
                    if !trail.coordinates.isEmpty {
                        MapViewSnapshot(coordinates: trail.coordinates)
                            .frame(height: 250)
                            .cornerRadius(12)
                            .padding()
                    }
                    
                    // Trail Info Cards
                    VStack(spacing: 12) {
                        InfoCard(
                            title: "Distance",
                            value: String(format: "%.2f km", trail.distanceInKilometers),
                            icon: "location.fill"
                        )
                        
                        InfoCard(
                            title: "Duration",
                            value: formatDuration(trail.duration),
                            icon: "clock.fill"
                        )
                        
                        InfoCard(
                            title: "Date",
                            value: trail.date.formatted(date: .abbreviated, time: .shortened),
                            icon: "calendar"
                        )
                    }
                    .padding()
                    
                    // Elevation/Speed Chart
                    if trail.coordinates.count > 1 {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Distance Profile")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            DistanceChart(coordinates: trail.coordinates)
                                .frame(height: 200)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                                .padding()
                        }
                    }
                    
                    // Coordinates List
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Coordinates (\(trail.coordinates.count))")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        VStack(spacing: 0) {
                            ForEach(Array(trail.coordinates.enumerated()), id: \.offset) { index, coordinate in
                                HStack {
                                    Text("Waypoint \(index + 1)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    
                                    Spacer()
                                    
                                    Text("\(String(format: "%.4f", coordinate.latitude)), \(String(format: "%.4f", coordinate.longitude))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(8)
                                
                                if index < trail.coordinates.count - 1 {
                                    Divider()
                                }
                            }
                        }
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .padding()
                    }
                }
            }
            .navigationTitle(trail.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: duration) ?? "0s"
    }
}

// MARK: - Map Snapshot View

struct MapViewSnapshot: View {
    let coordinates: [CLLocationCoordinate2D]
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    var body: some View {
        Map(position: $cameraPosition) {
            if !coordinates.isEmpty {
                MapPolyline(coordinates: coordinates)
                    .stroke(.blue, lineWidth: 3)
            }
        }
        .mapStyle(.standard)
        .onAppear {
            if !coordinates.isEmpty {
                let avg = CLLocationCoordinate2D(
                    latitude: coordinates.map { $0.latitude }.reduce(0, +) / Double(coordinates.count),
                    longitude: coordinates.map { $0.longitude }.reduce(0, +) / Double(coordinates.count)
                )
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: avg,
                        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
                    )
                )
            }
        }
    }
}

// MARK: - Info Card

struct InfoCard: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text(value)
                    .font(.headline)
                    .foregroundStyle(.primary)
            }
            
            Spacer()
        }
        .padding(12)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

// MARK: - Distance Chart

struct DistanceChart: View {
    let coordinates: [CLLocationCoordinate2D]
    
    var distanceData: [DistanceDataPoint] {
        guard coordinates.count > 1 else { return [] }
        
        var data: [DistanceDataPoint] = []
        var cumulativeDistance: Double = 0
        
        for i in 0..<coordinates.count - 1 {
            let loc1 = CLLocation(
                latitude: coordinates[i].latitude,
                longitude: coordinates[i].longitude
            )
            let loc2 = CLLocation(
                latitude: coordinates[i + 1].latitude,
                longitude: coordinates[i + 1].longitude
            )
            
            let segmentDistance = loc1.distance(from: loc2) / 1000 // Convert to km
            cumulativeDistance += segmentDistance
            
            data.append(
                DistanceDataPoint(
                    distance: cumulativeDistance,
                    waypoint: Double(i)
                )
            )
        }
        
        return data
    }
    
    var body: some View {
        if !distanceData.isEmpty {
            Chart(distanceData) { point in
                LineMark(
                    x: .value("Waypoint", point.waypoint),
                    y: .value("Distance (km)", point.distance)
                )
                .foregroundStyle(.blue)
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5))
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        }
    }
}

struct DistanceDataPoint: Identifiable {
    let id = UUID()
    let distance: Double
    let waypoint: Double
}

#Preview {
    let trail = Trail(
        title: "Example Trail",
        date: Date(),
        duration: 3600,
        coordinatesData: Trail.encodeCoordinates([
            CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
            CLLocationCoordinate2D(latitude: 37.7750, longitude: -122.4190),
            CLLocationCoordinate2D(latitude: 37.7751, longitude: -122.4185),
        ])
    )
    
    HistoryDetailView(trail: trail)
}
