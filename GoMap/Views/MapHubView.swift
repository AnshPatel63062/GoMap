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
    
    init(locationManager: LocationManager, modelContext: ModelContext) {
        let viewModel = MapViewModel(locationManager: locationManager, modelContext: modelContext)
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        ZStack {
            // Main Map
            Map(position: $viewModel.cameraPosition) {
                // Render all cached pins as annotations
                ForEach(cachedPins) { pin in
                    Annotation(pin.title, coordinate: pin.coordinate) {
                        PinAnnotationView(pin: pin)
                            .onTapGesture {
                                viewModel.selectedPin = pin
                            }
                    }
                }
                
                // Render active trail polyline
                if !viewModel.currentTrail.isEmpty {
                    MapPolyline(coordinates: viewModel.currentTrail)
                        .stroke(.blue, lineWidth: 3)
                }
            }
            .mapStyle(isHybridMode ? .hybrid : .standard)
            .ignoresSafeArea()
            
            // Floating Action Buttons
            VStack {
                HStack {
                    Button(action: toggleMapStyle) {
                        Image(systemName: "map.fill")
                            .padding()
                            .background(Color.white)
                            .foregroundStyle(.black)
                            .clipShape(Circle())
                            .shadow(radius: 4)
                    }
                    
                    Spacer()
                    
                    Button(action: viewModel.recenterMap) {
                        Image(systemName: "location.fill")
                            .padding()
                            .background(Color.white)
                            .foregroundStyle(.black)
                            .clipShape(Circle())
                            .shadow(radius: 4)
                    }
                }
                .padding()
                
                Spacer()
                
                VStack(spacing: 12) {
                    Button(action: viewModel.openSpotCreator) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.title2)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundStyle(.white)
                            .cornerRadius(10)
                    }
                    
                    Button(action: {
                        if viewModel.isTracking {
                            viewModel.stopTrackingTrail()
                        } else {
                            viewModel.startTrackingTrail()
                        }
                    }) {
                        Text(viewModel.isTracking ? "Stop Tracking" : "Start Tracking")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(viewModel.isTracking ? Color.red : Color.blue)
                            .foregroundStyle(.white)
                            .cornerRadius(10)
                    }
                }
                .padding()
            }
            .padding()
        }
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
        .onAppear {
            if !viewModel.locationManager.isAuthorized {
                viewModel.locationManager.requestPermission()
            } else {
                viewModel.recenterMap()
            }
        }
    }
    
    private func toggleMapStyle() {
        isHybridMode.toggle()
    }
}

// MAR: - Pin Annotation View

struct PinAnnotationView: View {
    let pin: CachePin
    
    var body: some View {
        VStack {
            Image(systemName: "mappin.circle.fill")
                .font(.title)
                .foregroundStyle(.red)
        }
        .frame(width: 44, height: 44)
        .background(Color.white)
        .clipShape(Circle())
        .shadow(radius: 2)
    }
}

// MARK: - Pin Detail Sheet

struct PinDetailSheet: View {
    let pin: CachePin
    let viewModel: MapViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(pin.title)
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if let imageData = pin.imageData, let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipped()
                                .cornerRadius(8)
                        }
                        
                        if !pin.notes.isEmpty {
                            VStack(alignment: .leading) {
                                Text("Notes")
                                    .fontWeight(.semibold)
                                Text(pin.notes)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        VStack(alignment: .leading) {
                            Text("Location")
                                .fontWeight(.semibold)
                            Text("\(String(format: "%.4f", pin.latitude)), \(String(format: "%.4f", pin.longitude))")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                        
                        VStack(alignment: .leading) {
                            Text("Created")
                                .fontWeight(.semibold)
                            Text(pin.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                }
                
                HStack {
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
                        Text("Close")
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

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: CachePin.self, Trail.self, configurations: config)
    return MapHubView(
        locationManager: LocationManager(),
        modelContext: container.mainContext
    )
}
