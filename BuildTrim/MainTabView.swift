//
//  MainTabView.swift
//  BuildTrim — Eave Trim
//
//  Custom 5-tab shell (Roofs · Fascia · Soffit · Vents · Reports) plus the
//  Roofs home tab with aggregate analytics and the roof list.
//

import SwiftUI

enum BTTab: Int, CaseIterable {
    case roofs, fascia, soffit, vents, reports
    var title: String {
        switch self {
        case .roofs: return "Roofs"
        case .fascia: return "Fascia"
        case .soffit: return "Soffit"
        case .vents: return "Vents"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .roofs: return "house.fill"
        case .fascia: return "ruler.fill"
        case .soffit: return "rectangle.grid.1x2.fill"
        case .vents: return "wind"
        case .reports: return "doc.text.fill"
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @State private var tab: BTTab = .roofs

    init() { Self.configureNavBar() }

    var body: some View {
        ZStack(alignment: .bottom) {
            BTColor.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .roofs:   NavigationView { RoofsTab() }.navigationViewStyle(StackNavigationViewStyle())
                case .fascia:  NavigationView { FasciaTab() }.navigationViewStyle(StackNavigationViewStyle())
                case .soffit:  NavigationView { SoffitTab() }.navigationViewStyle(StackNavigationViewStyle())
                case .vents:   NavigationView { VentsTab() }.navigationViewStyle(StackNavigationViewStyle())
                case .reports: NavigationView { ReportsTab() }.navigationViewStyle(StackNavigationViewStyle())
                }
            }
            .padding(.bottom, 64)

            customTabBar
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(BTTab.allCases, id: \.self) { item in
                let selected = tab == item
                Button(action: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { tab = item }
                    UISelectionFeedbackGenerator().selectionChanged()
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(selected ? theme.accent : BTColor.onDarkMuted)
                            .scaleEffect(selected ? 1.12 : 1)
                        Text(item.title)
                            .font(.system(size: 10, weight: selected ? .bold : .medium))
                            .foregroundColor(selected ? theme.accent : BTColor.onDarkMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .frame(height: 62)
        .background(
            BTColor.bgDeep
                .overlay(Rectangle().fill(BTColor.cardBorder.opacity(0.12)).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    static func configureNavBar() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(BTColor.bg)
        appearance.shadowColor = .clear
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().tintColor = UIColor(BTColor.primary)
    }
}

// MARK: - Roofs tab

struct RoofsTab: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @State private var pushID: UUID?

    var body: some View {
        ZStack {
            BTBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    analytics

                    HStack {
                        SectionLabel(text: "Your Eaves Runs", icon: "list.bullet.rectangle")
                        Spacer()
                    }

                    if store.roofs.isEmpty {
                        emptyState
                    } else {
                        ForEach(store.roofs) { roof in
                            NavigationLink(destination: RoofDetailView(roof: roof)) {
                                RoofRow(roof: roof)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
            }

            // Hidden programmatic link for "new roof → detail"
            NavigationLink(
                destination: pushID.flatMap { store.roof($0) }.map { RoofDetailView(roof: $0) },
                isActive: Binding(get: { pushID != nil }, set: { if !$0 { pushID = nil } })
            ) { EmptyView() }.hidden()
        }
        .navigationTitle("Build Trim")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: addRoof) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22)).foregroundColor(BTColor.primary)
                }
            }
            ToolbarItem(placement: .navigationBarLeading) {
                NavigationLink(destination: SettingsView()) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 19)).foregroundColor(BTColor.onDarkMuted)
                }
            }
        }
    }

    private var analytics: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                StatTile(value: "\(store.roofs.count)", label: "Eaves runs", icon: "house.fill", tint: BTColor.rafter)
                StatTile(value: String(format: "%.0f%@", store.totalLinear, theme.unitLength),
                         label: "Total trim run", icon: "ruler.fill", tint: BTColor.primary)
            }
            HStack(spacing: 10) {
                StatTile(value: "\(store.ventilatedCount)/\(max(store.roofs.count,0))",
                         label: "Ventilated", icon: "wind", tint: BTColor.airflow)
                StatTile(value: "\(store.openDefects)", label: "Open defects",
                         icon: "exclamationmark.triangle.fill", tint: store.openDefects > 0 ? BTColor.statusWarn : BTColor.statusOK)
            }
        }
    }

    private var emptyState: some View {
        BTCard {
            VStack(spacing: 14) {
                EaveWrapView(wrap: 1, airProgress: 0, eavesType: .boxed)
                    .frame(height: 140)
                Text("No eaves runs yet")
                    .font(.system(size: 17, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                Text("Add your first roof to start the fascia, soffit and ventilation plan.")
                    .font(.system(size: 13)).foregroundColor(BTColor.inkSecondary)
                    .multilineTextAlignment(.center)
                BTPrimaryButton(title: "Add First Roof", icon: "plus") { addRoof() }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func addRoof() {
        var r = RoofRecord()
        r.eavesType = EavesType(rawValue: UserDefaults.standard.string(forKey: "defaultEavesType") ?? "") ?? .boxed
        r.installSteps = EaveEngine.defaultSequence()
        store.addRoof(r)
        store.flash("Roof added")
        pushID = r.id
    }
}

// MARK: - Roof row

struct RoofRow: View {
    let roof: RoofRecord
    var body: some View {
        let s = EaveEngine.summary(for: roof)
        return BTCard {
            HStack(spacing: 14) {
                ZStack {
                    if let img = PhotoStore.load(roof.photoName) {
                        Image(uiImage: img).resizable().scaledToFill()
                            .frame(width: 56, height: 56).clipped().cornerRadius(12)
                    } else {
                        RoundedRectangle(cornerRadius: 12).fill(BTColor.cardBlue)
                            .frame(width: 56, height: 56)
                            .overlay(Image(systemName: roof.eavesType == .open ? "house" : "house.fill")
                                .foregroundColor(BTColor.rafter))
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(roof.title).font(.system(size: 16, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                        .lineLimit(1)
                    HStack(spacing: 8) {
                        StatusBadge(status: roof.status)
                        Text(String(format: "%.0f%@", s.totalLinear, "m"))
                            .font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: s.ventSufficient ? "wind" : "wind.slash")
                            .font(.system(size: 11))
                            .foregroundColor(s.ventSufficient ? BTColor.statusOK : BTColor.statusWarn)
                        Text(s.ventSufficient ? "Vented" : "Vent check")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(s.ventSufficient ? BTColor.statusOK : BTColor.statusWarn)
                        if !roof.defects.isEmpty {
                            Text("· \(roof.defects.count) defect\(roof.defects.count == 1 ? "" : "s")")
                                .font(.system(size: 11, weight: .medium)).foregroundColor(BTColor.statusDefect)
                        }
                    }
                }
                Spacer()
                ReadinessRing(progress: s.readiness, size: 50, lineWidth: 6)
            }
        }
    }
}
