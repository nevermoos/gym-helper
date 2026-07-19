import SwiftUI

struct SettingsView: View {
    @AppStorage("nickname") private var nickname = ""
    @AppStorage("app_language") private var language = "system"
    @StateObject private var goals = GoalsStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("个人资料") {
                    TextField("昵称", text: $nickname)
                }

                Section("目标") {
                    Stepper("每周训练天数：\(goals.weeklyGoal)",
                            value: Binding(get: { goals.weeklyGoal },
                                           set: { goals.weeklyGoal = $0 }),
                            in: 0...7)
                    ForEach(goals.exercises) { ex in
                        HStack {
                            Text(ex.localizedName)
                            Spacer()
                            Stepper("\(goals.dailyGoal(for: ex.id))",
                                    value: Binding(get: { goals.dailyGoal(for: ex.id) },
                                                   set: { goals.setDailyGoal($0, for: ex.id) }),
                                    in: 0...200)
                        }
                    }
                }

                Section("语言") {
                    Picker("界面语言", selection: $language) {
                        Text("跟随系统").tag("system")
                        Text("中文").tag("zh")
                        Text("English").tag("en")
                    }
                }

                Section {
                    if let url = URL(string: "x-apple-health://") {
                        Link("在健康 App 中查看", destination: url)
                    }
                } footer: {
                    Text("本应用仅读取健康数据用于本地统计，不会上传任何数据。")
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
