import SwiftUI

struct ProfileView: View {
    @AppStorage("nickname") private var nickname = ""
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    avatar
                    Text(nickname.isEmpty ? "健身爱好者" : nickname)
                        .font(.titleMedium)

                    Button {
                        showSettings = true
                    } label: {
                        Label("设置", systemImage: "gearshape")
                            .frame(maxWidth: .infinity)
                    }
                    .padding()
                    .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    .padding(.horizontal)
                }
                .padding(.top, 30)
            }
            .navigationTitle("我的")
            .background(Theme.background.ignoresSafeArea())
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }

    private var avatar: some View {
        Image(systemName: "person.crop.circle.fill")
            .resizable()
            .scaledToFit()
            .frame(width: 96, height: 96)
            .foregroundStyle(Theme.primary)
    }
}
