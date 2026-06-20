//
//  MainTabView.swift
//  TrimBuild
//
//  Custom themed tab bar + the 5 tab hubs (Rooms, Profiles, Corners, Cuts, Reports).
//

import SwiftUI

enum TBTab: Int, CaseIterable, Identifiable {
    case rooms, profiles, corners, cuts, reports
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .rooms: return "Rooms"
        case .profiles: return "Profiles"
        case .corners: return "Corners"
        case .cuts: return "Cuts"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .rooms: return "square.grid.2x2.fill"
        case .profiles: return "rectangle.grid.1x2.fill"
        case .corners: return "arrow.down.right.and.arrow.up.left"
        case .cuts: return "scissors"
        case .reports: return "doc.text.fill"
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var store: AppDataStore
    @State private var tab: TBTab = .rooms

    var body: some View {
        ZStack(alignment: .bottom) {
            TB.bgGradient.ignoresSafeArea()

            Group {
                switch tab {
                case .rooms:    RoomsHub()
                case .profiles: ProfilesHub()
                case .corners:  CornersHub()
                case .cuts:     CutsHub()
                case .reports:  ReportsHub()
                }
            }

            CustomTabBar(tab: $tab)
        }
    }
}

struct CustomTabBar: View {
    @Binding var tab: TBTab
    var body: some View {
        HStack(spacing: 0) {
            ForEach(TBTab.allCases) { t in
                let active = t == tab
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { tab = t }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if active {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(TB.primaryGradient)
                                    .frame(width: 44, height: 32)
                                    .shadow(color: TB.orangeGlow, radius: 8, y: 3)
                            }
                            Image(systemName: t.icon)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(active ? TB.onPrimary : TB.subtitleText)
                        }
                        .frame(height: 32)
                        Text(t.title)
                            .font(.system(size: 10, weight: active ? .bold : .semibold))
                            .foregroundColor(active ? TB.primary : TB.subtitleText)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .padding(.horizontal, 8)
        .background(
            TB.bgDeep
                .opacity(0.98)
                .overlay(Rectangle().fill(TB.divider).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// Shared bottom padding so content clears the floating tab bar.
extension View {
    func tabBarPadding() -> some View { self.padding(.bottom, 92) }
}
