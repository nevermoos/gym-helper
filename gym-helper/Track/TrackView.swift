import AVFoundation
import SwiftUI

struct TrackView: View {
    @StateObject private var viewModel = TrackViewModel()
    @State private var showPicker = false

    var body: some View {
        NavigationStack {
            ZStack {
                CameraPreview(previewLayer: viewModel.cameraManager.previewLayer)
                    .ignoresSafeArea()

                if let joints = viewModel.joints {
                    SkeletonOverlayView(joints: joints,
                                         previewLayer: viewModel.cameraManager.previewLayer)
                        .ignoresSafeArea()
                    AngleOverlayView(joints: joints,
                                     config: viewModel.selectedExercise,
                                     angle: viewModel.displayAngle,
                                     previewLayer: viewModel.cameraManager.previewLayer)
                        .ignoresSafeArea()
                }

                VStack {
                    topBar
                    Spacer()
                    if !viewModel.isRunning {
                        startButton
                    }
                    controlDock
                }
                .padding(.bottom, 8)

                if viewModel.cameraManager.authorizationDenied {
                    deniedOverlay
                }
            }
            .navigationTitle("训练")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .sheet(isPresented: $showPicker) {
                ExercisePickerView(exercises: viewModel.exercises,
                                   selected: viewModel.selectedExercise) { ex in
                    viewModel.select(ex)
                    showPicker = false
                }
            }
            .alert("保存结果", isPresented: $viewModel.showSaveAlert) {
                Button("好的", role: .cancel) {}
            } message: {
                Text(viewModel.saveMessage ?? "")
            }
            .onDisappear { viewModel.stop() }
        }
    }

    private var topBar: some View {
        HStack(alignment: .top) {
            Button {
                showPicker = true
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text("当前动作").font(.caption).foregroundStyle(.white.opacity(0.85))
                    Text(viewModel.selectedExercise.localizedName)
                        .font(.titleMedium).foregroundStyle(.white)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(viewModel.count)")
                    .font(.system(size: 56, weight: .bold)).foregroundStyle(.white)
                Text(stageText(viewModel.stage))
                    .font(.caption).foregroundStyle(.white.opacity(0.9))
            }
        }
        .padding()
        .background(LinearGradient(colors: [.black.opacity(0.5), .clear],
                                   startPoint: .top, endPoint: .bottom))
    }

    private var startButton: some View {
        Button {
            viewModel.start()
        } label: {
            Label("开始训练", systemImage: "play.fill")
                .font(.titleMedium)
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
                .background(Theme.primary)
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .shadow(radius: 10)
        }
    }

    private var controlDock: some View {
        HStack(spacing: 12) {
            dockButton("切换", systemImage: "list.bullet") { showPicker = true }
            dockButton("翻转", systemImage: "camera.rotate") { viewModel.switchCamera() }
            dockButton("静音", systemImage: viewModel.soundEnabled ? "speaker.wave.2" : "speaker.slash") {
                viewModel.soundEnabled.toggle()
            }
            dockButton("−1", systemImage: "minus") { viewModel.adjustCount(-1) }
            dockButton("重置", systemImage: "arrow.counterclockwise") { viewModel.resetCounter() }
            dockButton("+1", systemImage: "plus") { viewModel.adjustCount(1) }
            dockButton("保存", systemImage: "checkmark") { viewModel.confirmAndSave() }
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
        .padding(.horizontal, 16)
    }

    private func dockButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                Text(title).font(.caption)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
        }
    }

    private var deniedOverlay: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.fill").font(.largeTitle)
            Text("需要摄像头权限").font(.titleMedium)
            Text("请在系统设置中允许 gym-helper 访问摄像头，以使用实时动作计数。")
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.6))
    }

    private func stageText(_ stage: ExerciseCounter.Stage) -> String {
        switch stage {
        case .prepare: return "准备"
        case .up: return "伸展"
        case .down: return "屈曲"
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let previewLayer: AVCaptureVideoPreviewLayer

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        previewLayer.frame = view.bounds
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        previewLayer.frame = uiView.bounds
    }
}
