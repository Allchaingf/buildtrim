//
//  Editor.swift
//  BuildTrim — Eave Trim
//
//  Shared editing infrastructure used by every functional screen:
//  a per-screen RoofEditorViewModel (edits a copy, saves back to the store),
//  a styled chain-link to the next screen, and a 4-button action row.
//

import SwiftUI
import Combine

// MARK: - Editor view model

final class RoofEditorViewModel: ObservableObject {
    @Published var roof: RoofRecord
    init(_ roof: RoofRecord) { self.roof = roof }
    var summary: EaveSummary { EaveEngine.summary(for: roof) }
}

// MARK: - Screen scaffold

/// Standard dark-background scrollable screen with a big white title.
struct BTScreen<Content: View>: View {
    let title: String
    var subtitle: String?
    var hot: Bool = false           // 🔥 flagged screens
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            BTBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        if hot {
                            Text("🔥").font(.system(size: 18))
                        }
                    }
                    if let subtitle = subtitle {
                        Text(subtitle).font(.system(size: 14)).foregroundColor(BTColor.onDarkMuted)
                    }
                    content
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 40)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Action row (Set / Keep / Clear / Open Next)

struct ScreenActions<Destination: View>: View {
    let setTitle: String
    let keepTitle: String
    var clearTitle: String = "Clear Fields"
    var nextTitle: String?
    var nextDestination: Destination?
    let onSet: () -> Void
    let onKeep: () -> Void
    let onClear: () -> Void
    var onNextTap: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 10) {
            BTPrimaryButton(title: setTitle, icon: "checkmark.circle.fill", action: onSet)
            HStack(spacing: 10) {
                BTSecondaryButton(title: keepTitle, icon: "tray.and.arrow.down.fill", action: onKeep)
                BTGhostButton(title: clearTitle, icon: "xmark", tint: BTColor.onDarkMuted, action: onClear)
            }
            if let nextTitle = nextTitle, let dest = nextDestination {
                NavigationLink(destination: dest) {
                    HStack {
                        Text(nextTitle).fontWeight(.semibold)
                        Spacer()
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    .font(.system(size: 15))
                    .foregroundColor(BTColor.rafter)
                    .padding(.vertical, 13).padding(.horizontal, 16)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 14).fill(BTColor.bgSoft))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(BTColor.rafter.opacity(0.4), lineWidth: 1))
                }
                .simultaneousGesture(TapGesture().onEnded { onNextTap?() })
            }
        }
        .padding(.top, 4)
    }
}

// MARK: - Field group card

struct FieldCard<Content: View>: View {
    var header: String?
    @ViewBuilder var content: Content
    var body: some View {
        BTCard {
            VStack(alignment: .leading, spacing: 16) {
                if let header = header {
                    Text(header).font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                }
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Result strip (live computed read-out on a screen)

struct ResultStrip: View {
    let items: [(String, String)]
    var tint: Color = BTColor.primary
    var body: some View {
        BTCard(padding: 14) {
            HStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                    VStack(spacing: 3) {
                        Text(item.1).font(.system(size: 17, weight: .heavy)).foregroundColor(tint)
                            .minimumScaleFactor(0.6).lineLimit(1)
                        Text(item.0).font(.system(size: 10, weight: .medium)).foregroundColor(BTColor.inkSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    if idx < items.count - 1 {
                        Rectangle().fill(BTColor.cardBorder).frame(width: 1, height: 30)
                    }
                }
            }
        }
    }
}

// MARK: - Read-only row

struct InfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = BTColor.inkPrimary
    var body: some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundColor(BTColor.inkSecondary)
            Spacer()
            Text(value).font(.system(size: 14, weight: .bold)).foregroundColor(valueColor)
        }
    }
}

// MARK: - Photo button + preview

struct PhotoField: View {
    @Binding var photoName: String?
    var label: String = "Add Photo"
    @State private var showPicker = false
    @State private var showSource = false
    @State private var source: ImagePicker.Source = .library

    var body: some View {
        VStack(spacing: 10) {
            if let img = PhotoStore.load(photoName) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(height: 160).frame(maxWidth: .infinity).clipped()
                    .cornerRadius(12)
                    .overlay(
                        Button(action: { PhotoStore.delete(photoName); photoName = nil }) {
                            Image(systemName: "trash.fill").foregroundColor(.white)
                                .padding(8).background(Circle().fill(BTColor.danger))
                        }.padding(8),
                        alignment: .topTrailing
                    )
            }
            Button(action: { showSource = true }) {
                HStack {
                    Image(systemName: photoName == nil ? "camera.fill" : "arrow.triangle.2.circlepath")
                    Text(photoName == nil ? label : "Replace Photo").fontWeight(.semibold)
                }
                .font(.system(size: 14)).foregroundColor(BTColor.inkPrimary)
                .frame(maxWidth: .infinity).padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 11).fill(BTColor.cardBlue))
            }
        }
        .actionSheet(isPresented: $showSource) {
            ActionSheet(title: Text("Add Photo"), buttons: [
                .default(Text("Take Photo")) { source = .camera; showPicker = true },
                .default(Text("Choose from Library")) { source = .library; showPicker = true },
                .cancel()
            ])
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker(source: source) { img in
                if let old = photoName { PhotoStore.delete(old) }
                photoName = PhotoStore.save(img)
            }
        }
    }
}
