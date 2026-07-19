import SwiftUI

struct ExercisePickerView: View {
    let exercises: [ExerciseConfig]
    let selected: ExerciseConfig
    let onSelect: (ExerciseConfig) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(exercises) { ex in
                Button {
                    onSelect(ex)
                } label: {
                    HStack {
                        Image(systemName: "figure.walk")
                            .foregroundStyle(Theme.primary)
                        Text(ex.localizedName)
                        Spacer()
                        if ex.id == selected.id {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.primary)
                        }
                    }
                }
            }
            .navigationTitle("选择动作")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}
