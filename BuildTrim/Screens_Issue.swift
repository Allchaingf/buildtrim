//
//  Screens_Issue.swift
//  BuildTrim — Eave Trim
//
//  14 Defect & Vent Note · 16 Approval Signoff (finger signature)
//

import SwiftUI

// MARK: - 14 Defect & Vent Note

struct DefectNoteView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    @State private var photo: String?
    @State private var issue: DefectType = .saggingSoffit
    @State private var severity = 3
    @State private var fix = ""

    var body: some View {
        BTScreen(title: "Defect & Vent Note", subtitle: "Log sagging soffit, rot and no ventilation.") {
            ProjectHeader(roof: editor.roof)

            FieldCard(header: "New issue") {
                PhotoField(photoName: $photo, label: "Add Issue Photo")
                BTChipPicker(title: "Issue Type", options: DefectType.allCases, selection: $issue,
                             label: { $0.rawValue }, icon: { $0.icon })
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Severity").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                        Spacer()
                        Text("\(severity)/5").font(.system(size: 13, weight: .bold)).foregroundColor(sevColor)
                    }
                    HStack(spacing: 6) {
                        ForEach(1...5, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 4).fill(i <= severity ? sevColor : BTColor.cardBorder)
                                .frame(height: 14)
                                .onTapGesture { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { severity = i } }
                        }
                    }
                }
                BTTextField(title: "Fix Action", text: $fix, placeholder: "e.g. add soffit vents + dry the rafters")
            }

            if !editor.roof.defects.isEmpty {
                SectionLabel(text: "Logged Issues (\(editor.roof.defects.count))", icon: "exclamationmark.triangle.fill")
                ForEach(editor.roof.defects) { d in defectRow(d) }
            }

            ScreenActions(
                setTitle: "Pin Issue", keepTitle: "Keep Note",
                nextTitle: "Open Eaves Detail", nextDestination: RoofDetailView(roof: editor.roof),
                onSet: { pin() },
                onKeep: { save("Note kept") },
                onClear: { photo = nil; fix = ""; severity = 3 },
                onNextTap: { save() }
            )
        }
    }

    private var sevColor: Color {
        switch severity { case 1,2: return BTColor.statusOK; case 3: return BTColor.secondary; default: return BTColor.statusDefect }
    }

    private func defectRow(_ d: DefectNote) -> some View {
        BTCard(padding: 12) {
            HStack(spacing: 12) {
                if let img = PhotoStore.load(d.photoName) {
                    Image(uiImage: img).resizable().scaledToFill().frame(width: 46, height: 46).clipped().cornerRadius(9)
                } else {
                    ZStack { RoundedRectangle(cornerRadius: 9).fill(BTColor.cardBlue).frame(width: 46, height: 46)
                        Image(systemName: d.type.icon).foregroundColor(d.severity >= 4 ? BTColor.danger : BTColor.primary) }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(d.type.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                    Text(d.fixAction.isEmpty ? "Severity \(d.severity)/5" : d.fixAction)
                        .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary).lineLimit(1)
                }
                Spacer()
                Text("\(d.severity)").font(.system(size: 15, weight: .heavy))
                    .foregroundColor(d.severity >= 4 ? BTColor.danger : BTColor.secondary)
                Button(action: { remove(d) }) { Image(systemName: "trash").foregroundColor(BTColor.danger) }
            }
        }
    }

    private func pin() {
        var note = DefectNote(type: issue, severity: severity, fixAction: fix)
        note.photoName = photo
        editor.roof.defects.insert(note, at: 0)
        if issue == .noVentilation || issue == .rot { editor.roof.status = .attention }
        if severity >= 4 { editor.roof.status = .defect }
        photo = nil; fix = ""; severity = 3
        save("Issue pinned")
    }
    private func remove(_ d: DefectNote) {
        PhotoStore.delete(d.photoName)
        editor.roof.defects.removeAll { $0.id == d.id }
        save("Issue removed")
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - Signature pad

struct SignaturePad: View {
    @Binding var strokes: [[CGPointCodable]]
    @State private var current: [CGPointCodable] = []

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12).fill(Color.white)
            RoundedRectangle(cornerRadius: 12).stroke(BTColor.cardBorder, lineWidth: 1)
            // committed strokes
            ForEach(Array(strokes.enumerated()), id: \.offset) { _, stroke in
                StrokeShape(points: stroke).stroke(BTColor.inkPrimary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            StrokeShape(points: current).stroke(BTColor.inkPrimary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            if strokes.isEmpty && current.isEmpty {
                Text("Sign here").font(.system(size: 14)).foregroundColor(BTColor.inkMuted)
            }
        }
        .frame(height: 150)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { v in current.append(CGPointCodable(v.location)) }
            .onEnded { _ in if !current.isEmpty { strokes.append(current); current = [] } })
    }
}

struct StrokeShape: Shape {
    let points: [CGPointCodable]
    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: first.cg)
        for pt in points.dropFirst() { p.addLine(to: pt.cg) }
        return p
    }
}

// MARK: - 16 Approval Signoff

struct ApprovalSignoffView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }
    private let decisions = ["Approved", "Rejected", "Pending"]

    var body: some View {
        BTScreen(title: "Approval Signoff", subtitle: "Review the evidence and record a clear decision.") {
            ProjectHeader(roof: editor.roof)

            // Evidence thumbnails
            let photos = evidence
            if !photos.isEmpty {
                SectionLabel(text: "Evidence", icon: "photo.stack.fill")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(photos.enumerated()), id: \.offset) { _, name in
                            if let img = PhotoStore.load(name) {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(width: 90, height: 90).clipped().cornerRadius(12)
                            }
                        }
                    }
                }
            }

            FieldCard(header: "Decision") {
                BTTextField(title: "Reviewer", text: $editor.roof.signoff.reviewer, placeholder: "Name")
                StringChips(title: "Decision", options: decisions, selection: $editor.roof.signoff.decision)
                BTTextField(title: "Comment", text: $editor.roof.signoff.comment, placeholder: "Notes for the record")
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Signature").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                        Spacer()
                        Button(action: { editor.roof.signoff.signedStrokes = [] }) {
                            Text("Clear").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.danger)
                        }
                    }
                    SignaturePad(strokes: $editor.roof.signoff.signedStrokes)
                }
                if let d = editor.roof.signoff.date {
                    InfoRow(label: "Signed", value: dateText(d), valueColor: BTColor.statusOK)
                }
            }

            ScreenActions(
                setTitle: "Approve Roof", keepTitle: "Keep Signoff",
                nextTitle: "Open Reports", nextDestination: ReportsExportView(roof: editor.roof),
                onSet: { approve() },
                onKeep: { editor.roof.signoff.date = Date(); save("Signoff kept") },
                onClear: { editor.roof.signoff = Signoff() },
                onNextTap: { save() }
            )
        }
    }

    private var evidence: [String] {
        var names: [String] = []
        if let p = editor.roof.photoName { names.append(p) }
        names.append(contentsOf: editor.roof.defects.compactMap { $0.photoName })
        return names
    }

    private func approve() {
        editor.roof.signoff.decision = editor.roof.signoff.decision == "Rejected" ? "Rejected" : "Approved"
        editor.roof.signoff.date = Date()
        if editor.roof.signoff.decision == "Approved" && editor.roof.status != .defect {
            if editor.summary.ventSufficient { editor.roof.status = .ventilated }
        }
        save("Roof signed off")
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    private func dateText(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f.string(from: d)
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}
