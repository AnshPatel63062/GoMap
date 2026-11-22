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
    
    @State private var selectedChartMode: ChartMode = .elevation
    @State private var exportURL: URL?
    
    enum ChartMode: String, CaseIterable, Identifiable {
        case elevation = "Elevation"
        case speed = "Speed"
        
        var id: String { rawValue }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Route Map Snapshot
                if !trail.coordinates.isEmpty {
                    TrailMapSnapshotView(waypoints: trail.waypoints)
                        .frame(height: 260)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color(.separator), lineWidth: 0.5)
                        )
                        .padding(.horizontal)
                        .padding(.top, 8)
                }
                
                // Primary Metrics Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    MetricCard(
                        title: "Distance",
                        value: trail.formattedDistance,
                        icon: "figure.walk",
                        tint: .blue
                    )
                    
                    MetricCard(
                        title: "Duration",
                        value: trail.formattedDuration,
                        icon: "clock.fill",
                        tint: .orange
                    )
                    
                    MetricCard(
                        title: "Avg Pace",
                        value: trail.formattedPace,
                        icon: "speedometer",
                        tint: .green
                    )
                    
                    MetricCard(
                        title: "Elevation Gain",
                        value: String(format: "+%.0f m", trail.elevationGain),
                        icon: "arrow.up.right",
                        tint: .purple
                    )
                }
                .padding(.horizontal)
                
                // Elevation & Speed Interactive Charts
                if trail.waypoints.count > 1 {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Telemetry Profile")
                                .font(.headline)
                            
                            Spacer()
                            
                            Picker("Chart Mode", selection: $selectedChartMode) {
                                ForEach(ChartMode.allCases) { mode in
                                    Text(mode.rawValue).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 180)
                        }
                        .padding(.horizontal)
                        
                        TrailTelemetryChart(
                            waypoints: trail.waypoints,
                            mode: selectedChartMode
                        )
                        .frame(height: 220)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(14)
                        .padding(.horizontal)
                    }
                }
                
                // Waypoint Telemetry Summary
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Trail Details")
                            .font(.headline)
                        Spacer()
                        Text("\(trail.waypoints.count) Waypoints")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                    
                    VStack(spacing: 8) {
                        DetailRow(label: "Recorded On", value: trail.date.formatted(date: .abbreviated, time: .shortened))
                        Divider()
                        DetailRow(label: "Elevation Range", value: String(format: "%.0f m - %.0f m", trail.minAltitude, trail.maxAltitude))
                        Divider()
                        DetailRow(label: "Elevation Loss", value: String(format: "-%.0f m", trail.elevationLoss))
                        if trail.duration > 0 {
                            Divider()
                            DetailRow(label: "Avg Speed", value: String(format: "%.1f km/h", trail.averageSpeedKmh))
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 24)
        }
        .navigationTitle(trail.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let url = exportURL {
                    ShareLink(item: url) {
                        Label("Export GPX", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .onAppear {
            exportURL = GPXService.createExportURL(for: trail)
        }
    }
}

// MARK: - Metric Card

private struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                    .font(.subheadline)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

private struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }
}

// MARK: - Map Snapshot View

private struct TrailMapSnapshotView: View {
    let waypoints: [TrailWaypoint]
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    var body: some View {
        Map(position: $cameraPosition) {
            // Polyline
            MapPolyline(coordinates: waypoints.map(\.coordinate))
                .stroke(.blue, lineWidth: 4)
            
            // Start Pin
            if let start = waypoints.first {
                Annotation("Start", coordinate: start.coordinate) {
                    Circle()
                        .fill(.green)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
            }
            
            // Finish Pin
            if let end = waypoints.last, waypoints.count > 1 {
                Annotation("Finish", coordinate: end.coordinate) {
                    Circle()
                        .fill(.red)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
            }
        }
        .mapStyle(.standard)
        .onAppear {
            calculateRegion()
        }
    }
    
    private func calculateRegion() {
        guard !waypoints.isEmpty else { return }
        let lats = waypoints.map(\.latitude)
        let lons = waypoints.map(\.longitude)
        
        guard let minLat = lats.min(), let maxLat = lats.max(),
              let minLon = lons.min(), let maxLon = lons.max() else { return }
        
        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2.0,
            longitude: (minLon + maxLon) / 2.0
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.01, (maxLat - minLat) * 1.4),
            longitudeDelta: max(0.01, (maxLon - minLon) * 1.4)
        )
        cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
    }
}

// MARK: - Telemetry Profile Chart

private struct TrailTelemetryChart: View {
    let waypoints: [TrailWaypoint]
    let mode: HistoryDetailView.ChartMode
    
    struct ChartDataPoint: Identifiable {
        let id = UUID()
        let distanceKm: Double
        let altitudeMeters: Double
        let speedKmh: Double
    }
    
    private var chartPoints: [ChartDataPoint] {
        guard waypoints.count > 1 else { return [] }
        
        var points: [ChartDataPoint] = []
        var runningDistance: Double = 0.0
        
        for i in 0..<waypoints.count {
            if i > 0 {
                let loc1 = CLLocation(latitude: waypoints[i - 1].latitude, longitude: waypoints[i - 1].longitude)
                let loc2 = CLLocation(latitude: waypoints[i].latitude, longitude: waypoints[i].longitude)
                runningDistance += loc1.distance(from: loc2) / 1000.0
            }
            
            let speedKmh = max(0.0, waypoints[i].speed * 3.6) // m/s to km/h
            points.append(
                ChartDataPoint(
                    distanceKm: runningDistance,
                    altitudeMeters: waypoints[i].altitude,
                    speedKmh: speedKmh
                )
            )
        }
        return points
    }
    
    var body: some View {
        let data = chartPoints
        
        if data.isEmpty {
            Text("Insufficient telemetry data")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            Chart(data) { pt in
                if mode == .elevation {
                    AreaMark(
                        x: .value("Distance (km)", pt.distanceKm),
                        y: .value("Elevation (m)", pt.altitudeMeters)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue.opacity(0.35), .blue.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    
                    LineMark(
                        x: .value("Distance (km)", pt.distanceKm),
                        y: .value("Elevation (m)", pt.altitudeMeters)
                    )
                    .foregroundStyle(.blue)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                } else {
                    AreaMark(
                        x: .value("Distance (km)", pt.distanceKm),
                        y: .value("Speed (km/h)", pt.speedKmh)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.green.opacity(0.35), .green.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    
                    LineMark(
                        x: .value("Distance (km)", pt.distanceKm),
                        y: .value("Speed (km/h)", pt.speedKmh)
                    )
                    .foregroundStyle(.green)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                }
            }
            .chartXAxisLabel("Distance (km)")
            .chartYAxisLabel(mode == .elevation ? "Altitude (m)" : "Speed (km/h)")
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5))
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        }
    }
}
