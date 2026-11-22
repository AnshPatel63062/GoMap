//
//  ExplorerDashboardView.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ExplorerDashboardView: View {
    @StateObject private var viewModel: ExplorerViewModel
    @Query private var trails: [Trail]
    @Query private var pins: [CachePin]
    @State private var isShowingFileImporter: Bool = false
    
    init(modelContext: ModelContext) {
        let viewModel = ExplorerViewModel(modelContext: modelContext)
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Category Picker
                Picker("Category", selection: $viewModel.selectedTab) {
                    Text("Trails (\(trails.count))").tag(ExplorerViewModel.ExplorerTab.trails)
                    Text("Spots (\(pins.count))").tag(ExplorerViewModel.ExplorerTab.pins)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                
                // Search Field
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    
                    TextField("Search by name...", text: $viewModel.searchText)
                        .textFieldStyle(.plain)
                    
                    if !viewModel.searchText.isEmpty {
                        Button {
                            viewModel.searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.bottom, 8)
                
                // Tab Content
                if viewModel.selectedTab == .trails {
                    TrailsListView(
                        trails: viewModel.filteredAndSortedTrails(trails),
                        viewModel: viewModel
                    )
                } else {
                    PinsListView(
                        pins: viewModel.filteredPins(pins),
                        viewModel: viewModel
                    )
                }
            }
            .navigationTitle("Explorer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // GPX File Import Button
                    Button {
                        isShowingFileImporter = true
                    } label: {
                        Label("Import GPX", systemImage: "square.and.arrow.down")
                    }
                    
                    // Sort Menu
                    if viewModel.selectedTab == .trails {
                        Menu {
                            ForEach(ExplorerViewModel.SortOption.allCases) { option in
                                Button {
                                    viewModel.sortOption = option
                                } label: {
                                    HStack {
                                        Text(option.rawValue)
                                        if viewModel.sortOption == option {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: "arrow.up.arrow.down.circle")
                        }
                    }
                }
            }
            .fileImporter(
                isPresented: $isShowingFileImporter,
                allowedContentTypes: [UTType(filenameExtension: "gpx") ?? .xml],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let selectedURL = urls.first {
                        viewModel.importGPX(from: selectedURL)
                    }
                case .failure(let error):
                    viewModel.errorMessage = "Failed to select file: \(error.localizedDescription)"
                    viewModel.isShowingError = true
                }
            }
            .alert("Import Error", isPresented: $viewModel.isShowingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "An unknown error occurred.")
            }
        }
    }
}

// MARK: - Trails List View

private struct TrailsListView: View {
    let trails: [Trail]
    let viewModel: ExplorerViewModel
    
    var body: some View {
        if trails.isEmpty {
            ContentUnavailableView(
                "No Trails Recorded",
                systemImage: "figure.hiking",
                description: Text("Start tracking a hike from the Map screen or import a .gpx file.")
            )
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

// MARK: - Trail Row View

private struct TrailRowView: View {
    let trail: Trail
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(trail.title)
                .font(.headline)
                .foregroundStyle(.primary)
            
            HStack(spacing: 12) {
                Label(trail.formattedDistance, systemImage: "figure.walk")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Label(trail.formattedDuration, systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Label(String(format: "+%.0fm", trail.elevationGain), systemImage: "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Text(trail.date.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Pins List View

private struct PinsListView: View {
    let pins: [CachePin]
    let viewModel: ExplorerViewModel
    @State private var selectedPin: CachePin?
    
    var body: some View {
        if pins.isEmpty {
            ContentUnavailableView(
                "No Spots Saved",
                systemImage: "mappin.slash",
                description: Text("Tap 'Drop Spot' on the Map screen to save your favorite locations.")
            )
        } else {
            List {
                ForEach(pins) { pin in
                    Button {
                        selectedPin = pin
                    } label: {
                        PinRowView(pin: pin)
                    }
                }
                .onDelete { indexSet in
                    indexSet.forEach { index in
                        viewModel.deletePin(pins[index])
                    }
                }
            }
            .listStyle(.insetGrouped)
            .sheet(item: $selectedPin) { pin in
                PinReadOnlySheet(pin: pin)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

// MARK: - Pin Row View

private struct PinRowView: View {
    let pin: CachePin
    
    var body: some View {
        HStack(spacing: 12) {
            if let data = pin.imageData, let img = UIImage(data: data) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.red.opacity(0.12))
                        .frame(width: 48, height: 48)
                    Image(systemName: "mappin.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.red)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(pin.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                if !pin.notes.isEmpty {
                    Text(pin.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                
                Text(pin.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            
            Spacer()
        }
        .padding(.vertical, 2)
    }
}

private struct PinReadOnlySheet: View {
    let pin: CachePin
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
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
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
