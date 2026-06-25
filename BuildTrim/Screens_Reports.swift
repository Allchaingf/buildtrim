//
//  Screens_Reports.swift
//  BuildTrim — Eave Trim
//
//  Reports tab · 17 Reminders Center · 18 Reports & Export (PDF)
//

import SwiftUI

// MARK: - Reports tab

struct ReportsTab: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager

    var body: some View {
        ZStack {
            BTBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    BTCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "doc.text.fill").foregroundColor(BTColor.primary).font(.system(size: 22))
                                Text("Eaves Analytics").font(.system(size: 17, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                                Spacer()
                            }
                            HStack(spacing: 10) {
                                miniStat(String(format: "%.0f%@", store.totalLinear, theme.unitLength), "Board run")
                                miniStat("\(store.ventilatedCount)/\(store.roofs.count)", "Ventilated")
                                miniStat("\(Int(store.averageReadiness * 100))%", "Avg ready")
                            }
                        }
                    }

                    NavigationLink(destination: RemindersCenterView()) {
                        actionCard("Reminders Center", "Upkeep nudges: vents, joints, board", "bell.badge.fill", BTColor.secondary)
                    }.buttonStyle(PlainButtonStyle())

                    if store.roofs.isEmpty {
                        EmptyTabState(icon: "doc.text", text: "Add a roof to generate a report or PDF.")
                    } else {
                        SectionLabel(text: "Per-roof Reports", icon: "tray.full.fill")
                        ForEach(store.roofs) { roof in
                            NavigationLink(destination: ReportsExportView(roof: roof)) {
                                reportRow(roof)
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
            }
        }
        .navigationTitle("Reports")
    }

    private func miniStat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.system(size: 16, weight: .heavy)).foregroundColor(BTColor.primary).minimumScaleFactor(0.6).lineLimit(1)
            Text(l).font(.system(size: 10)).foregroundColor(BTColor.inkSecondary)
        }.frame(maxWidth: .infinity)
    }
    private func actionCard(_ t: String, _ s: String, _ icon: String, _ c: Color) -> some View {
        BTCard {
            HStack(spacing: 12) {
                ZStack { RoundedRectangle(cornerRadius: 12).fill(BTColor.cardBlue).frame(width: 44, height: 44)
                    Image(systemName: icon).foregroundColor(c).font(.system(size: 18)) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.system(size: 15, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                    Text(s).font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(BTColor.inkMuted)
            }
        }
    }
    private func reportRow(_ roof: RoofRecord) -> some View {
        let s = EaveEngine.summary(for: roof)
        return BTCard {
            HStack(spacing: 12) {
                ReadinessRing(progress: s.readiness, size: 44, lineWidth: 5)
                VStack(alignment: .leading, spacing: 3) {
                    Text(roof.title).font(.system(size: 15, weight: .bold)).foregroundColor(BTColor.inkPrimary).lineLimit(1)
                    Text("\(s.fasciaBoards + s.soffitBoards) boards · \(theme.money(s.estimatedCost))")
                        .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                }
                Spacer()
                Image(systemName: "square.and.arrow.up").foregroundColor(BTColor.primary)
            }
        }
    }
}

// MARK: - 17 Reminders Center

struct RemindersCenterView: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject private var notifier = NotificationManager.shared

    @State private var kind: ReminderKind = .checkVents
    @State private var when = Date().addingTimeInterval(3600)
    @State private var repeats: ReminderRepeat = .once
    @State private var roofID: UUID?

    var body: some View {
        BTScreen(title: "Reminders Center", subtitle: "Local nudges for upkeep.") {
            if !notifier.authorized {
                BTCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack { Image(systemName: "bell.slash.fill").foregroundColor(BTColor.statusWarn)
                            Text("Notifications off").font(.system(size: 14, weight: .bold)).foregroundColor(BTColor.inkPrimary) }
                        Text("Allow notifications so Build Trim can nudge you to check vents and joints.")
                            .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                        BTSecondaryButton(title: "Enable Notifications", icon: "bell.fill") {
                            notifier.requestAuthorization()
                        }
                    }
                }
            }

            FieldCard(header: "New reminder") {
                BTChipPicker(title: "Reminder Type", options: ReminderKind.allCases, selection: $kind,
                             label: { $0.rawValue }, icon: { $0.icon })
                Text(kind.body).font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                VStack(alignment: .leading, spacing: 6) {
                    Text("When").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                    DatePicker("", selection: $when).labelsHidden().accentColor(BTColor.primary)
                        .foregroundColor(BTColor.inkPrimary)
                }
                roofPicker
                BTSegmented(title: "Repeat", options: ReminderRepeat.allCases, selection: $repeats) { $0.rawValue }
            }

            VStack(spacing: 10) {
                BTPrimaryButton(title: "Add Reminder", icon: "bell.badge.fill") { add() }
                HStack(spacing: 10) {
                    BTSecondaryButton(title: "Keep Reminders", icon: "tray.and.arrow.down.fill") {
                        store.flash("Reminders saved")
                    }
                    BTGhostButton(title: "Clear Fields", icon: "xmark", tint: BTColor.onDarkMuted) {
                        when = Date().addingTimeInterval(3600); repeats = .once; roofID = nil; kind = .checkVents
                    }
                }
            }

            if !store.reminders.isEmpty {
                SectionLabel(text: "Scheduled (\(store.reminders.count))", icon: "bell.fill")
                ForEach(store.reminders) { rem in reminderRow(rem) }
            }
        }
        .onAppear { notifier.refreshAuthorization() }
    }

    private var roofPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Roof").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip("All roofs", roofID == nil) { roofID = nil }
                    ForEach(store.roofs) { r in
                        chip(r.title, roofID == r.id) { roofID = r.id }
                    }
                }
            }
        }
    }
    private func chip(_ t: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Text(t).font(.system(size: 13, weight: .semibold)).lineLimit(1)
            .foregroundColor(on ? .white : BTColor.inkSecondary)
            .padding(.horizontal, 13).padding(.vertical, 9)
            .background(ZStack { Capsule().fill(Color.white); if on { Capsule().fill(BTGradient.primaryButton) } })
            .overlay(Capsule().stroke(BTColor.cardBorder, lineWidth: on ? 0 : 1))
            .onTapGesture(perform: act)
    }

    private func reminderRow(_ rem: EaveReminder) -> some View {
        BTCard(padding: 12) {
            HStack(spacing: 12) {
                ZStack { Circle().fill(BTColor.cardBlue).frame(width: 40, height: 40)
                    Image(systemName: rem.kind.icon).foregroundColor(BTColor.secondary) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(rem.kind.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(BTColor.inkPrimary).lineLimit(1)
                    Text("\(dateText(rem.date)) · \(rem.repeats.rawValue)")
                        .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                    if let rid = rem.roofID, let r = store.roof(rid) {
                        Text(r.title).font(.system(size: 11)).foregroundColor(BTColor.rafter).lineLimit(1)
                    }
                }
                Spacer()
                Button(action: { store.deleteReminder(rem); store.flash("Reminder removed") }) {
                    Image(systemName: "trash").foregroundColor(BTColor.danger)
                }
            }
        }
    }

    private func add() {
        let rem = EaveReminder(kind: kind, date: when, roofID: roofID, repeats: repeats)
        store.addReminder(rem)
        store.flash("Reminder scheduled")
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    private func dateText(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f.string(from: d)
    }
}

// MARK: - 18 Reports & Export

struct ReportsExportView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    let roof: RoofRecord

    private let allSections = ["Lengths", "Fascia & Soffit", "Ventilation", "Corners & Fixings", "Cost", "Defects"]
    @State private var included: Set<String> = ["Lengths", "Fascia & Soffit", "Ventilation", "Corners & Fixings", "Cost", "Defects"]
    @State private var format = "PDF"
    @State private var notes = ""
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var generated = false

    var body: some View {
        BTScreen(title: "Reports & Export", subtitle: "Build a clean local report or PDF.") {
            ProjectHeader(roof: roof)

            FieldCard(header: "Include sections") {
                ForEach(allSections, id: \.self) { sec in
                    Button(action: { toggle(sec) }) {
                        HStack {
                            Image(systemName: included.contains(sec) ? "checkmark.square.fill" : "square")
                                .foregroundColor(included.contains(sec) ? BTColor.primary : BTColor.inkMuted)
                            Text(sec).font(.system(size: 14, weight: .semibold)).foregroundColor(BTColor.inkPrimary)
                            Spacer()
                        }
                    }.buttonStyle(PlainButtonStyle())
                }
                StringChips(title: "Format", options: ["PDF", "Plain Text"], selection: $format)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Notes").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                    TextEditor(text: $notes).frame(height: 60).font(.system(size: 13)).foregroundColor(BTColor.inkPrimary)
                        .padding(6).background(RoundedRectangle(cornerRadius: 11).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(BTColor.cardBorder, lineWidth: 1))
                }
            }

            if generated { reportPreview }

            VStack(spacing: 10) {
                BTPrimaryButton(title: "Generate Report", icon: "doc.text.magnifyingglass") {
                    withAnimation { generated = true }; store.flash("Report generated")
                }
                HStack(spacing: 10) {
                    BTSecondaryButton(title: "Export PDF", icon: "arrow.down.doc.fill") { exportPDF() }
                    BTGhostButton(title: "Share Locally", icon: "square.and.arrow.up") { exportPDF(share: true) }
                }
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private var reportPreview: some View {
        let s = EaveEngine.summary(for: roof)
        return BTCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Report preview").font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                Divider()
                if included.contains("Lengths") {
                    previewLine("Eaves run", String(format: "%.1f%@", roof.eavesLength, theme.unitLength))
                    previewLine("Total trim", String(format: "%.1f%@", s.totalLinear, theme.unitLength))
                }
                if included.contains("Fascia & Soffit") {
                    previewLine("Fascia boards", "\(s.fasciaBoards)")
                    previewLine("Soffit boards", "\(s.soffitBoards)")
                }
                if included.contains("Ventilation") {
                    previewLine("Vent result", s.ventSufficient ? "Ventilated ✓" : "Add vents ✗")
                }
                if included.contains("Corners & Fixings") {
                    previewLine("Corners/joints", "\(s.cornersTotal)")
                    previewLine("Fixings", "\(s.fixingsTotal)")
                }
                if included.contains("Cost") {
                    previewLine("Estimated total", theme.money(s.estimatedCost))
                }
                if included.contains("Defects") {
                    previewLine("Defects logged", "\(roof.defects.count)")
                }
            }
        }
    }
    private func previewLine(_ k: String, _ v: String) -> some View {
        HStack { Text(k).font(.system(size: 13)).foregroundColor(BTColor.inkSecondary); Spacer()
            Text(v).font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.inkPrimary) }
    }

    private func toggle(_ sec: String) {
        if included.contains(sec) { included.remove(sec) } else { included.insert(sec) }
    }

    private func exportPDF(share: Bool = false) {
        let s = EaveEngine.summary(for: roof)
        if let url = ReportPDF.build(roof: roof, summary: s, sections: included,
                                     currency: theme.currencySymbol, unit: theme.unitLength, notes: notes) {
            shareURL = url
            showShare = true
            store.flash("PDF ready")
        } else {
            store.flash("Could not build PDF")
        }
    }
}
