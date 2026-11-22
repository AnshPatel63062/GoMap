//
//  MapHubView.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import SwiftUI
import MapKit
import SwiftData

struct MapHubView: View {
    @StateObject private var viewModel: MapViewModel
    @Query private var cachedPins: [CachePin]
    @State private var isHybridMode: Bool = false
    
    init(locationManager: any LocationServiceProtocol, modelContext: ModelContext) {
        let viewModel = MapViewModel(locationManager: locationManager, modelContext: modelContext)
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        ZStack {
            // Main Map Canvas
            Map(position: $viewModel.cameraPosition) {
                // Render all saved pins
                ForEach(cachedPins) { pin in
                    Annotation(pin.title, coordinate: pin.coordinate) {
                        PinAnnotationView(pin: pin)
                            .onTapGesture {
                                viewModel.selectedPin = pin
                            }
                    }
                }
                
                // Render live active trail polyline
                if !viewModel.currentTrailCoordinates.isEmpty {
                    MapPolyline(coordinates: viewModel.currentTrailCoordinates)
                        .stroke(.blue, lineWidth: 4)
                }
            }
            .mapStyle(isHybridMode ? .hybrid : .standard)
            .ignoresSafeArea(edges: .top)
            
            // Map Floating Controls & Overlays
            VStack {
                // Top Action Bar
                HStack {
                    Button(action: { isHybridMode.toggle() }) {
                        Image(systemName: isHybridMode ? "map.fill" : "globe.americas.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .shadow(radius: 3)
                    }
                    
                    Spacer()
                    
                    Button(action: viewModel.recenterMap) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .shadow(radius: 3)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 50)
                
                Spacer()
                
                // Bottom Section: Live Tracking HUD or Idle Start Buttons
                if viewModel.isTracking {
                    LiveTrackingHUD(viewModel: viewModel)
                        .padding(.horizontal)
                        .padding(.bottom, 20)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    IdleControlPanel(viewModel: viewModel)
                        .padding(.horizontal)
                        .padding(.bottom, 20)
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.isTracking)
        .sheet(item: $viewModel.selectedPin) { pin in
            PinDetailSheet(pin: pin, viewModel: viewModel)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $viewModel.isShowingSpotCreator) {
            if let location = viewModel.creatorLocation {
                SpotCreatorView(
                    latitude: location.latitude,
                    longitude: location.longitude,
                    viewModel: viewModel,
                    isPresented: $viewModel.isShowingSpotCreator
                )
            }
        }
        .sheet(isPresented: $viewModel.isShowingFinishSheet) {
            FinishTrailSheet(viewModel: viewModel)
                .presentationDetents([.fraction(0.35)])
        }
        .onAppear {
            if !viewModel.locationManager.isAuthorized {
                viewModel.locationManager.requestPermission()
            } else {
                viewModel.recenterMap()
            }
        }
    }
}

// MARK: - Live Tracking HUD

private struct LiveTrackingHUD: View {
    @ObservedObject var viewModel: MapViewModel
    @State private var showingDiscardAlert = false
    
    var body: some View {
        VStack(spacing: 14) {
            // Live Telemetry Row
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TIME")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    Text(viewModel.formattedElapsedTime)
                        .font(.title2)
                        .fontWeight(.bold)
                        .monospacedDigit()
                }
                
                Divider().frame(height: 30)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("DISTANCE")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.2f km", viewModel.activeDistanceKm))
                        .font(.title2)
                        .fontWeight(.bold)
                }
                
                Divider().frame(height: 30)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("PACE")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    Text(viewModel.formattedActivePace)
                        .font(.title2)
                        .fontWeight(.bold)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
            
            // Action Buttons Row
            HStack(spacing: 12) {
                // Discard Button
                Button(role: .destructive) {
                    showingDiscardAlert = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 48, height: 48)
                        .background(Color(.systemGray5))
                        .clipShape(Circle())
                }
                .alert("Discard Trail?", isPresented: $showingDiscardAlert) {
                    Button("Discard", role: .destructive) {
                        viewModel.discardActiveTrail()
                    }
                    Button("Keep Tracking", role: .cancel) { }
                } message: {
                    Text("Are you sure you want to discard this recorded hike? This cannot be undone.")
                }
                
                // Pause / Resume Button
                Button {
                    viewModel.togglePause()
                } label: {
                    Label(
                        viewModel.isPaused ? "Resume" : "Pause",
                        systemImage: viewModel.isPaused ? "play.fill" : "pause.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(viewModel.isPaused ? Color.green : Color.orange)
                    .foregroundStyle(.white)
                    .cornerRadius(12)
                }
                
                // Finish Button
                Button {
                    viewModel.promptFinishTrail()
                } label: {
                    Text("Finish")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                }
            }
        }
        .padding(16)
        .background(.ultraThickMaterial)
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }
}

// MARK: - Idle Control Panel

private struct IdleControlPanel: View {
    @ObservedObject var viewModel: MapViewModel
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: viewModel.openSpotCreator) {
                HStack {
                    Image(systemName: "mappin.and.ellipse")
                    Text("Drop Spot")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color(.secondarySystemBackground))
                .foregroundStyle(.primary)
                .cornerRadius(14)
                .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
            }
            
            Button(action: viewModel.startTrackingTrail) {
                HStack {
                    Image(systemName: "record.circle")
                    Text("Start Hike")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color.blue)
                .foregroundStyle(.white)
                .cornerRadius(14)
                .shadow(color: .blue.opacity(0.3), radius: 6, y: 3)
            }
        }
    }
}

// MARK: - Finish Trail Sheet

private struct FinishTrailSheet: View {
    @ObservedObject var viewModel: MapViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextField("Trail Name", text: $viewModel.finishedTrailTitle)
                    .textFieldStyle(.roundedBorder)
                    .font(.body)
                
                HStack(spacing: 12) {
                    Button("Cancel", role: .cancel) {
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.bordered)
                    
                    Button("Save Trail") {
                        viewModel.saveFinishedTrail()
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .navigationTitle("Save Your Trail")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Pin Annotation View

private struct PinAnnotationView: View {
    let pin: CachePin
    
    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "mappin.circle.fill")
                .font(.title)
                .foregroundStyle(.red)
                .background(Circle().fill(.white))
        }
        .shadow(radius: 2)
    }
}

// MARK: - Pin Detail Sheet

private struct PinDetailSheet: View {
    let pin: CachePin
    let viewModel: MapViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(pin.title)
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if let imageData = pin.imageData, let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 220)
                                .clipped()
                                .cornerRadius(12)
                        }
                        
                        if !pin.notes.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Notes")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text(pin.notes)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Location")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Text(String(format: "%.5f, %.5f", pin.latitude, pin.longitude))
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Created")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Text(pin.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                }
                
                HStack(spacing: 12) {
                    Button(role: .destructive) {
                        viewModel.deletePin(pin)
                        dismiss()
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    
                    Button {
                        dismiss()
                    } label: {
                        Text("Done")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
