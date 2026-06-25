//
//  RoofDetailView.swift
//  BuildTrim — Eave Trim
//
//  Screen 15 "Eaves Detail" — the passport card for one eaves run and the
//  hub that routes to every functional screen.
//

import SwiftUI

struct RoofDetailView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @Environment(\.presentationMode) private var presentationMode
    @StateObject private var editor: RoofEditorViewModel
    @State private var showDelete = false

    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    private var roof: RoofRecord { editor.roof }

    var body: some View {
        ZStack {
            BTBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    passportCard
                    resultStrip
                    detailFields
                    quickActions
                    SectionLabel(text: "Eaves Workflow", icon: "square.grid.2x2.fill")
                    actionGrid
                    dangerZone
                }
                .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
            }
        }
        .navigationTitle("Eaves Detail")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { store.update(editor.roof) }
        .alert(isPresented: $showDelete) {
            Alert(title: Text("Delete this roof?"),
                  message: Text("This removes the eaves run, its photos and reminders. This cannot be undone."),
                  primaryButton: .destructive(Text("Delete")) {
                    store.deleteRoof(roof.id)
                    presentationMode.wrappedValue.dismiss()
                  },
                  secondaryButton: .cancel())
        }
    }

    // MARK: Passport card

    private var passportCard: some View {
        BTCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Roof title", text: $editor.roof.title)
                            .font(.system(size: 19, weight: .heavy)).foregroundColor(BTColor.inkPrimary)
                        StatusBadge(status: roof.status)
                    }
                    Spacer()
                    EaveWrapView(wrap: 1, airProgress: 0, eavesType: roof.eavesType, showVents: true)
                        .frame(width: 96, height: 96)
                }
                if let img = PhotoStore.load(roof.photoName) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 150).frame(maxWidth: .infinity).clipped().cornerRadius(12)
                }
            }
        }
    }

    private var resultStrip: some View {
        let s = editor.summary
        return ResultStrip(items: [
            ("Trim run", String(format: "%.0f%@", s.totalLinear, theme.unitLength)),
            ("Vent", s.ventSufficient ? "OK" : "Check"),
            ("Boards", "\(s.fasciaBoards + s.soffitBoards)"),
            ("Ready", "\(Int(s.readiness * 100))%")
        ])
    }

    // MARK: Editable summary fields

    private var detailFields: some View {
        FieldCard(header: "Summary") {
            statusPicker
            BTSegmented(title: "Priority", options: Priority.allCases, selection: $editor.roof.priority) { $0.rawValue }
            HStack(spacing: 12) {
                BTNumberField(title: "Eaves \(theme.unitLength)", value: $editor.roof.eavesLength, unit: theme.unitLength)
                BTNumberField(title: "Verge \(theme.unitLength)", value: $editor.roof.vergeLength, unit: theme.unitLength)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Notes").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                TextEditor(text: $editor.roof.notes)
                    .frame(height: 80).font(.system(size: 14)).foregroundColor(BTColor.inkPrimary)
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 11).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(BTColor.cardBorder, lineWidth: 1))
            }
        }
    }

    private var statusPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Status").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(RoofStatus.allCases) { st in
                        let on = roof.status == st
                        HStack(spacing: 5) {
                            Image(systemName: st.icon).font(.system(size: 11))
                            Text(st.rawValue).font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(on ? .white : BTColor.inkSecondary)
                        .padding(.horizontal, 11).padding(.vertical, 8)
                        .background(Capsule().fill(on ? st.color : Color.white))
                        .overlay(Capsule().stroke(BTColor.cardBorder, lineWidth: on ? 0 : 1))
                        .onTapGesture {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { editor.roof.status = st }
                        }
                    }
                }
            }
        }
    }

    // MARK: Quick actions

    private var quickActions: some View {
        VStack(spacing: 10) {
            BTPrimaryButton(title: "Update Roof", icon: "checkmark.circle.fill") {
                store.update(editor.roof); store.flash("Roof updated")
            }
            HStack(spacing: 10) {
                BTSecondaryButton(title: "Duplicate", icon: "doc.on.doc.fill") {
                    store.update(editor.roof); store.duplicate(roof.id)
                }
                NavigationLink(destination: EavesPhotoMarkupView(roof: roof)) {
                    linkChip("Open Markup", "photo.on.rectangle.angled")
                }
                NavigationLink(destination: ReportsExportView(roof: roof)) {
                    linkChip("Reports", "doc.text.fill")
                }
            }
        }
    }

    private func linkChip(_ t: String, _ icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon); Text(t).fontWeight(.semibold)
        }
        .font(.system(size: 13)).foregroundColor(BTColor.bg)
        .frame(maxWidth: .infinity).padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 14).fill(BTColor.cardBlue))
    }

    // MARK: Action grid (routes to all functional screens)

    private var actionGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: cols, spacing: 12) {
            gridLink("Eaves Capture", "ruler", AnyView(EavesCaptureView(roof: roof)))
            gridLink("Photo Markup", "photo.on.rectangle.angled", AnyView(EavesPhotoMarkupView(roof: roof)))
            gridLink("Fascia Run", "ruler.fill", AnyView(FasciaRunView(roof: roof)), hot: true)
            gridLink("Soffit Run", "rectangle.grid.1x2.fill", AnyView(SoffitRunView(roof: roof)), hot: true)
            gridLink("Ventilation", "wind", AnyView(VentilationView(roof: roof)), hot: true)
            gridLink("Bargeboard", "triangle.fill", AnyView(BargeboardView(roof: roof)))
            gridLink("Corners & Joints", "square.on.square", AnyView(CornersJointsView(roof: roof)))
            gridLink("Rafter Prep", "scissors", AnyView(RafterEndPrepView(roof: roof)))
            gridLink("Gutter Brackets", "drop.fill", AnyView(GutterBracketView(roof: roof)))
            gridLink("Material List", "list.bullet.clipboard.fill", AnyView(MaterialListView(roof: roof)))
            gridLink("Cost Estimate", "dollarsign.circle.fill", AnyView(CostEstimateView(roof: roof)))
            gridLink("Layout Board", "square.grid.3x3.fill", AnyView(LayoutBoardView(roof: roof)))
            gridLink("Install Sequence", "list.number", AnyView(InstallSequenceView(roof: roof)))
            gridLink("Defect Note", "exclamationmark.bubble.fill", AnyView(DefectNoteView(roof: roof)))
            gridLink("Approval Signoff", "signature", AnyView(ApprovalSignoffView(roof: roof)))
            gridLink("Reports & Export", "square.and.arrow.up.fill", AnyView(ReportsExportView(roof: roof)))
        }
    }

    private func gridLink(_ title: String, _ icon: String, _ dest: AnyView, hot: Bool = false) -> some View {
        NavigationLink(destination: dest) {
            BTCard(padding: 13) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10).fill(BTColor.cardBlue).frame(width: 36, height: 36)
                        Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundColor(BTColor.primary)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 3) {
                            Text(title).font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                                .lineLimit(1).minimumScaleFactor(0.8)
                            if hot { Text("🔥").font(.system(size: 10)) }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var dangerZone: some View {
        Button(action: { showDelete = true }) {
            HStack { Image(systemName: "trash.fill"); Text("Delete Roof").fontWeight(.semibold) }
                .font(.system(size: 15)).foregroundColor(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14).fill(BTColor.danger))
        }
        .padding(.top, 6)
    }
}
