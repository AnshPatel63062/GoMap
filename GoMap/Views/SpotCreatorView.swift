//
//  SpotCreatorView.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import SwiftUI
import PhotosUI
import SwiftData

struct SpotCreatorView: View {
    let latitude: Double
    let longitude: Double
    let viewModel: MapViewModel
    @Binding var isPresented: Bool
    
    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var imageData: Data?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Location Details") {
                    HStack {
                        Text("Latitude")
                        Spacer()
                        Text(String(format: "%.4f", latitude))
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Longitude")
                        Spacer()
                        Text(String(format: "%.4f", longitude))
                            .foregroundStyle(.secondary)
                    }
                }
                
                Section("Spot Information") {
                    TextField("Title", text: $title)
                        .disableAutocorrection(true)
                    
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                        .disableAutocorrection(true)
                }
                
                Section("Photo") {
                    if let selectedImage {
                        VStack {
                            Image(uiImage: selectedImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipped()
                                .cornerRadius(8)
                            
                            Button(role: .destructive) {
                                self.selectedImage = nil
                                self.imageData = nil
                                self.selectedPhotoItem = nil
                            } label: {
                                Label("Remove Photo", systemImage: "trash")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    } else {
                        PhotosPicker(
                            selection: $selectedPhotoItem,
                            matching: .images,
                            photoLibrary: .shared()
                        ) {
                            Label("Select Photo", systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(8)
                        }
                    }
                }
                
                Section {
                    Button(action: saveCachePin) {
                        Text("Create Pin")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(title.isEmpty)
                }
            }
            .navigationTitle("Create a Spot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
        .onChange(of: selectedPhotoItem) { oldValue, newValue in
            Task {
                if let data = try? await newValue?.loadTransferable(type: Data.self) {
                    selectedImage = UIImage(data: data)
                    imageData = data
                }
            }
        }
    }
    
    private func saveCachePin() {
        viewModel.createCachePin(
            title: title,
            notes: notes,
            latitude: latitude,
            longitude: longitude,
            imageData: imageData
        )
    }
}

#Preview {
    @Previewable @State var isPresented = true
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: CachePin.self, Trail.self, configurations: config)
    let viewModel = MapViewModel(
        locationManager: LocationManager(),
        modelContext: container.mainContext
    )
    
    SpotCreatorView(
        latitude: 37.7749,
        longitude: -122.4194,
        viewModel: viewModel,
        isPresented: $isPresented
    )
}
