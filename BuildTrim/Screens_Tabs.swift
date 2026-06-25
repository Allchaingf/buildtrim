//
//  Screens_Tabs.swift
//  BuildTrim — Eave Trim
//
//  Fascia + Soffit tabs: pick a roof, jump straight into its run editor.
//

import SwiftUI

struct FasciaTab: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    var body: some View {
        RunTabScaffold(
            title: "Fascia",
            heading: "Fascia Runs",
            blurb: "Lay the lobing board along every eave. Pick a roof to set lengths, board size and joints.",
            icon: "ruler.fill",
            empty: "Add a roof to lay out its fascia.",
            rowValue: { r in
                let s = EaveEngine.summary(for: r)
                return "\(s.fasciaBoards) boards · \(String(format: "%.1f%@", s.fasciaLinear, theme.unitLength))"
            },
            destination: { AnyView(FasciaRunView(roof: $0)) }
        )
    }
}

struct SoffitTab: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    var body: some View {
        RunTabScaffold(
            title: "Soffit",
            heading: "Soffit Runs",
            blurb: "Close the underside of the eave. Pick a roof to set soffit width, board type and fixings.",
            icon: "rectangle.grid.1x2.fill",
            empty: "Add a roof to run its soffit.",
            rowValue: { r in
                let s = EaveEngine.summary(for: r)
                return "\(s.soffitBoards) boards · \(String(format: "%.1f%@²", s.soffitArea, theme.unitLength))"
            },
            destination: { AnyView(SoffitRunView(roof: $0)) }
        )
    }
}

// Shared list scaffold for the Fascia / Soffit tabs.
struct RunTabScaffold: View {
    @EnvironmentObject var store: AppStore
    let title: String
    let heading: String
    let blurb: String
    let icon: String
    let empty: String
    let rowValue: (RoofRecord) -> String
    let destination: (RoofRecord) -> AnyView

    var body: some View {
        ZStack {
            BTBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    BTCard {
                        HStack(spacing: 12) {
                            ZStack { RoundedRectangle(cornerRadius: 12).fill(BTColor.cardBlue).frame(width: 46, height: 46)
                                Image(systemName: icon).foregroundColor(BTColor.primary).font(.system(size: 20)) }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(heading).font(.system(size: 17, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                                Text(blurb).font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                            }
                        }
                    }
                    if store.roofs.isEmpty {
                        EmptyTabState(icon: icon, text: empty)
                    } else {
                        SectionLabel(text: "Choose a Roof", icon: "list.bullet")
                        ForEach(store.roofs) { roof in
                            NavigationLink(destination: destination(roof)) {
                                BTCard {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            if let img = PhotoStore.load(roof.photoName) {
                                                Image(uiImage: img).resizable().scaledToFill().frame(width: 44, height: 44).clipped().cornerRadius(10)
                                            } else {
                                                RoundedRectangle(cornerRadius: 10).fill(BTColor.cardBlue).frame(width: 44, height: 44)
                                                    .overlay(Image(systemName: "house.fill").foregroundColor(BTColor.rafter))
                                            }
                                        }
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(roof.title).font(.system(size: 15, weight: .bold)).foregroundColor(BTColor.inkPrimary).lineLimit(1)
                                            Text(rowValue(roof)).font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right").foregroundColor(BTColor.inkMuted)
                                    }
                                }
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
            }
        }
        .navigationTitle(title)
    }
}
