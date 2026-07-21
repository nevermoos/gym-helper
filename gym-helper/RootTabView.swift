import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("今日", systemImage: "house.fill") }

            TrackView()
                .tabItem { Label("训练", systemImage: "camera.viewfinder") }

            ChartsView()
                .tabItem { Label("趋势", systemImage: "chart.bar.fill") }

            ProfileView()
                .tabItem { Label("我的", systemImage: "person.fill") }
        }
        .accentColor(Theme.primary)
    }
}
