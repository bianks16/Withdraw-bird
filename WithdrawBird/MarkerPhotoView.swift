//
//  MarkerPhotoView.swift
//  WithdrawBird   (Screen 12)
//
//  Photo log for drug labels, prescriptions or birds, with notes.
//  Camera + library via ImagePicker; blobs stored in Documents.
//

import SwiftUI

struct MarkerPhotoView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    var flockId: UUID? = nil

    @State private var showSourceDialog = false
    @State private var pickerSource: UIImagePickerController.SourceType?
    @State private var pendingImage: UIImage?
    @State private var showNoteSheet = false
    @State private var noteText = ""

    private var photos: [MarkerPhoto] {
        let base = flockId == nil ? data.photos : data.photos.filter { $0.flockId == flockId }
        return base.sorted { $0.date > $1.date }
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    AppButton(title: "Add Photo", icon: "camera.fill", kind: .primary) { showSourceDialog = true }
                    if photos.isEmpty {
                        Card { EmptyState(icon: "photo.on.rectangle", title: "No photos yet",
                                          message: "Snap drug labels, prescriptions or affected birds for your records.") }
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(photos) { photo in photoCell(photo) }
                        }
                    }
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle("Photos")
        .navigationBarTitleDisplayMode(.inline)
        .actionSheet(isPresented: $showSourceDialog) {
            ActionSheet(title: Text("Add photo"), buttons: [
                .default(Text("Take photo")) { pickerSource = .camera },
                .default(Text("Choose from library")) { pickerSource = .photoLibrary },
                .cancel()
            ])
        }
        .sheet(item: Binding(get: { pickerSource.map { SourceWrapper(type: $0) } },
                             set: { pickerSource = $0?.type })) { wrapper in
            ImagePicker(sourceType: wrapper.type) { image in
                pendingImage = image
                noteText = ""
                showNoteSheet = true
            }
        }
        .sheet(isPresented: $showNoteSheet) {
            noteSheet
        }
    }

    private var noteSheet: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                VStack(spacing: 16) {
                    if let img = pendingImage {
                        Image(uiImage: img).resizable().scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    Card { LabeledField(label: "Note", placeholder: "What is this photo?", text: $noteText) }
                    AppButton(title: "Save Photo", icon: "checkmark", kind: .primary) { savePending() }
                    Spacer()
                }
                .padding(16)
            }
            .navigationTitle("New Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { pendingImage = nil; showNoteSheet = false }.foregroundColor(p.textSecondary)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func photoCell(_ photo: MarkerPhoto) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                if let img = Persistence.loadPhoto(photo.fileName) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 120).frame(maxWidth: .infinity)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12).fill(p.bgSecondary).frame(height: 120)
                        .overlay(Image(systemName: "photo").foregroundColor(p.textMuted))
                }
                Button(action: { data.deletePhoto(photo); Haptics.warning() }) {
                    Image(systemName: "trash.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(p.block)
                        .background(Circle().fill(Color.white))
                }
                .padding(6)
            }
            if !photo.note.isEmpty {
                Text(photo.note).font(AppFont.rounded(11)).foregroundColor(p.textSecondary).lineLimit(2)
            }
            Text(photo.date.dayMonth).font(AppFont.rounded(10)).foregroundColor(p.textMuted)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 14).fill(p.card))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.border, lineWidth: 1))
    }

    private func savePending() {
        guard let img = pendingImage, let fileName = Persistence.savePhoto(img) else {
            showNoteSheet = false; return
        }
        let photo = MarkerPhoto(flockId: flockId, fileName: fileName, note: noteText.trimmed)
        data.addPhoto(photo)
        pendingImage = nil
        showNoteSheet = false
        Haptics.success()
    }
}

private struct SourceWrapper: Identifiable {
    let type: UIImagePickerController.SourceType
    var id: Int { type.rawValue }
}
