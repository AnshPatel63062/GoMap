//
//  ExplorerDashboardView.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import SwiftUI
import SwiftData

struct ExplorerDashboardView: View {
    @StateObject private var viewModel: ExplorerViewModel
    @Query private var trails: [Trail]
    @Query private var pins: [CachePin]
    @State private var selectedTrail: Trail?
    
    init(modelContext: ModelContext) {
        let viewModel = ExplorerViewModel(modelContext: modelContext)
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                // Tab Picker
                Picker("Category", selection: $viewModel.selectedTab) {
                    Text("My Trails").tag(ExplorerViewModel.ExplorerTab.trails)
                    Text("Saved Pins").tag(ExplorerViewModel.ExplorerTab.pins)
                }
                .pickerStyle(.segmented)
                .padding()
                
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.gray)
                    
                    TextField("Search", text: $viewModel.searchText)
                        .textFieldStyle(.plain)
                    
                    if !viewModel.searchText.isEmpty {
                        Button(action: { viewModel.searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.gray)
                        }
                    }
                }
                .padding(8)
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .padding()
                
                // Content List
                if viewModel.selectedTab == .trails {
                    TrailsList(
                        trails: viewModel.filteredTrails(trails),
                        viewModel: viewModel,
                        selectedTrail: $selectedTrail
                    )
                } else {
                    PinsList(
                        pins: viewModel.filteredPins(pins),
                        viewModel: viewModel
                    )
                }
            }
            .navigationTitle("GeoCache Explorer")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $selectedTrail) { trail in
                HistoryDetailView(trail: trail)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

// MARK: - Trails List

struct TrailsList: View {
    let trails: [Trail]
    let viewModel: ExplorerViewModel
    @Binding var selectedTrail: Trail?
    
    var body: some View {
        if trails.isEmpty {
            VStack {
                Image(systemName: "figure.walk")
                    .font(.system(size: 48))
                    .foregroundStyle(.gray)
                Text("No Trails Yet")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text("Start tracking to record your first trail")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGray6))
        } else {
            List {
                ForEach(trails) { trail in
                    NavigationLink(destination: HistoryDetailView(trail: trail)) {
                        TrailRowView(trail: trail)
                    }
                }
                .onDelete { indexSet in
                    indexSet.forEach { index in
                        viewModel.deleteTrail(trails[index])
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

struct TrailRowView: View {
    let trail: Trail
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(trail.title)
                .font(.headline)
            
            HStack(spacing: 16) {
                Label {
                    Text(trail.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                } icon: {
                    Image(systemName: "calendar")
                }
                
                Label {
                    Text(String(format: "%.2f km", trail.distanceInKilometers))
                        .font(.caption)
                } icon: {
                    Image(systemName: "location.fill")
                }
                
                Label {
                    Text(formatDuration(trail.duration))
                        .font(.caption)
                } icon: {
                    Image(systemName: "clock.fill")
                }
            }
            .foregroundStyle(.secondary)
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: duration) ?? "0s"
    }
}

// MARK: - Pins List

struct PinsList: View {
    let pins: [CachePin]
    let viewModel: ExplorerViewModel
    
    var body: some View {
        if pins.isEmpty {
            VStack {
                Image(systemName: "mappin")
                    .font(.system(size: 48))
                    .foregroundStyle(.gray)
                Text("No Pins Saved")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text("Create a pin on the map to get started")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGray6))
        } else {
            List {
                ForEach(pins) { pin in
                    PinRowView(pin: pin)
                }
                .onDelete { indexSet in
                    indexSet.forEach { index in
                        viewModel.deletePin(pins[index])
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

struct PinRowView: View {
    let pin: CachePin
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(pin.title)
                .font(.headline)
            
            if !pin.notes.isEmpty {
                Text(pin.notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            HStack(spacing: 16) {
                Label {
                    Text(pin.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption2)
                } icon: {
                    Image(systemName: "calendar")
                }
                
                Label {
                    Text("\(String(format: "%.4f", pin.latitude)), \(String(format: "%.4f", pin.longitude))")
                        .font(.caption2)
                } icon: {
                    Image(systemName: "location.fill")
                }
            }
            .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: CachePin.self, Trail.self, configurations: config)
    return ExplorerDashboardView(
        modelContext: container.mainContext
    )
}
