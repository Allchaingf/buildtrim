//
//  Screens_Capture.swift
//  BuildTrim — Eave Trim
//
//  01 Eaves Capture · 02 Eaves Photo Markup
//

import SwiftUI

// Shared read-only project header used at the top of every functional screen.
struct ProjectHeader: View {
    let roof: RoofRecord
    var body: some View {
        BTCard(padding: 13) {
            HStack(spacing: 10) {
                Image(systemName: "house.fill").foregroundColor(BTColor.primary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Project / Roof").font(.system(size: 10, weight: .medium)).foregroundColor(BTColor.inkMuted)
                    Text(roof.title).font(.system(size: 15, weight: .bold)).foregroundColor(BTColor.inkPrimary).lineLimit(1)
                }
                Spacer()
                StatusBadge(status: roof.status)
            }
        }
    }
}

// MARK: - 01 Eaves Capture

struct EavesCaptureView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    var body: some View {
        BTScreen(title: "Eaves Capture", subtitle: "Enter eaves and verge lengths.") {
            ProjectHeader(roof: editor.roof)

            EaveWrapView(wrap: 1, airProgress: 0, eavesType: editor.roof.eavesType, showVents: false)
                .frame(height: 150)
                .background(RoundedRectangle(cornerRadius: 18).fill(BTColor.bgSoft))

            let s = editor.summary
            ResultStrip(items: [
                ("Fascia run", String(format: "%.1f%@", s.fasciaLinear, theme.unitLength)),
                ("Soffit area", String(format: "%.1f%@²", s.soffitArea, theme.unitLength)),
                ("Total run", String(format: "%.1f%@", s.totalLinear, theme.unitLength))
            ])

            FieldCard(header: "Measurements") {
                BTSegmented(title: "Eaves Type", options: EavesType.allCases, selection: $editor.roof.eavesType) { $0.rawValue }
                HStack(spacing: 12) {
                    BTNumberField(title: "Eaves Length", value: $editor.roof.eavesLength, unit: theme.unitLength)
                    BTNumberField(title: "Verge Length", value: $editor.roof.vergeLength, unit: theme.unitLength)
                }
                BTSegmented(title: "Roof Type (size)", options: RoofGeometry.allCases, selection: $editor.roof.geometry) { $0.rawValue }
                BTNumberField(title: "Tolerance", value: $editor.roof.tolerance, unit: "mm")
            }

            ScreenActions(
                setTitle: "Lock Roof", keepTitle: "Keep Measure",
                nextTitle: "Open Fascia Run",
                nextDestination: FasciaRunView(roof: editor.roof),
                onSet: {
                    if editor.roof.status == .planning { editor.roof.status = .inProgress }
                    save("Roof locked")
                },
                onKeep: { save("Measure kept") },
                onClear: {
                    editor.roof.eavesLength = 0; editor.roof.vergeLength = 0; editor.roof.tolerance = 5
                },
                onNextTap: { save() }
            )
        }
    }
    private func save(_ msg: String = "Saved") { store.update(editor.roof); store.flash(msg) }
}

// MARK: - 02 Eaves Photo Markup

struct EavesPhotoMarkupView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    @State private var markupPhoto: String?
    @State private var markType: DefectType = .looseFascia
    @State private var severity = 3
    @State private var caption = ""

    var body: some View {
        BTScreen(title: "Eaves Photo Markup", subtitle: "Photo the eaves and mark rafter ends.") {
            ProjectHeader(roof: editor.roof)

            FieldCard(header: "Capture & Mark") {
                PhotoField(photoName: $markupPhoto, label: "Add Eaves Photo")
                BTChipPicker(title: "Mark Area", options: DefectType.allCases, selection: $markType,
                             label: { $0.rawValue }, icon: { $0.icon })
                severityRow
                BTTextField(title: "Caption", text: $caption, placeholder: "e.g. rotten rafter end, left corner")
            }

            if !editor.roof.defects.isEmpty {
                SectionLabel(text: "Pinned Markups", icon: "mappin.circle.fill")
                ForEach(editor.roof.defects) { d in
                    markupRow(d)
                }
            }

            ScreenActions(
                setTitle: "Pin Markup", keepTitle: "Keep Markup",
                nextTitle: "Open Fascia Run",
                nextDestination: FasciaRunView(roof: editor.roof),
                onSet: { pin() },
                onKeep: { save("Markup kept") },
                onClear: { markupPhoto = nil; caption = ""; severity = 3 },
                onNextTap: { save() }
            )
        }
    }

    private var severityRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Severity").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                Spacer()
                Text("\(severity)/5").font(.system(size: 13, weight: .bold)).foregroundColor(severityColor)
            }
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(i <= severity ? severityColor : BTColor.cardBorder)
                        .frame(height: 12)
                        .onTapGesture { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { severity = i } }
                }
            }
        }
    }
    private var severityColor: Color {
        switch severity { case 1,2: return BTColor.statusOK; case 3: return BTColor.secondary; default: return BTColor.statusDefect }
    }

    private func markupRow(_ d: DefectNote) -> some View {
        BTCard(padding: 12) {
            HStack(spacing: 12) {
                if let img = PhotoStore.load(d.photoName) {
                    Image(uiImage: img).resizable().scaledToFill().frame(width: 46, height: 46).clipped().cornerRadius(9)
                } else {
                    Image(systemName: d.type.icon).foregroundColor(BTColor.primary)
                        .frame(width: 46, height: 46).background(RoundedRectangle(cornerRadius: 9).fill(BTColor.cardBlue))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(d.type.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                    Text(d.fixAction.isEmpty ? "Severity \(d.severity)/5" : d.fixAction)
                        .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary).lineLimit(1)
                }
                Spacer()
                Button(action: { remove(d) }) {
                    Image(systemName: "trash").foregroundColor(BTColor.danger)
                }
            }
        }
    }

    private func pin() {
        var note = DefectNote(type: markType, severity: severity, fixAction: caption)
        note.photoName = markupPhoto
        editor.roof.defects.insert(note, at: 0)
        markupPhoto = nil; caption = ""; severity = 3
        if editor.roof.status == .planning { editor.roof.status = .inProgress }
        save("Markup pinned")
    }
    private func remove(_ d: DefectNote) {
        PhotoStore.delete(d.photoName)
        editor.roof.defects.removeAll { $0.id == d.id }
        save("Markup removed")
    }
    private func save(_ msg: String = "Saved") { store.update(editor.roof); store.flash(msg) }
}
