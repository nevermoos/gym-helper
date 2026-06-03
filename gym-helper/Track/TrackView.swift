import SwiftUI
import AVFoundation
import UIKit

/// 承载相机预览层的容器视图：在 `layoutSubviews` 中同步 `previewLayer.frame`，
/// 无论 SwiftUI 何时布局都能保证预览层尺寸正确，彻底规避零尺寸黑屏。
final class PreviewContainerView: UIView {
    var cameraLayer: CALayer?

    override func layoutSubviews() {
        super.layoutSubviews()
        cameraLayer?.frame = bounds
    }
}

/// 摄像头预览承载视图：将 CameraManager 的 previewLayer 嵌入 SwiftUI。
struct CameraPreviewRepresentable: UIViewRepresentable {
    let previewLayer: AVCaptureVideoPreviewLayer

    func makeUIView(context: Context) -> PreviewContainerView {
        let view = PreviewContainerView()
        view.backgroundColor = .black
        previewLayer.videoGravity = .resizeAspectFill
        view.cameraLayer = previewLayer
        view.layer.addSublayer(previewLayer)
        previewLayer.frame = view.bounds
        return view
    }

    func updateUIView(_ uiView: PreviewContainerView, context: Context) {
        previewLayer.frame = uiView.bounds
    }
}

extension ExerciseCounter.Stage {
    /// 阶段中文标签。
    var label: String {
        switch self {
        case .prepare: return "准备"
        case .up: return "上"
        case .down: return "下"
        }
    }
}

struct TrackView: View {
    @StateObject private var viewModel = TrackViewModel()
    @AppStorage("sound_enabled") private var soundEnabled = true
    @Environment(\.scenePhase) private var scenePhase
    @State private var isVisible = false

    var body: some View {
        Group {
            if viewModel.cameraManager.authorizationDenied {
                permissionView
            } else if viewModel.cameraManager.cameraUnavailable {
                unavailableView
            } else {
                trainingUI
            }
        }
        .onAppear {
            isVisible = true
            viewModel.soundEnabled = soundEnabled
            if scenePhase == .active { viewModel.activateCamera() }
        }
        .onDisappear {
            isVisible = false
            viewModel.deactivateCamera()
        }
        .onChange(of: scenePhase) { _, phase in
            guard isVisible else { return }
            if phase == .active { viewModel.activateCamera() }
            if phase == .background { viewModel.deactivateCamera() }
        }
        .onChange(of: soundEnabled) { _, enabled in viewModel.soundEnabled = enabled }
        .alert("提示", isPresented: $viewModel.showSaveAlert) {
            Button("好的", role: .cancel) {}
        } message: {
            if let msg = viewModel.saveMessage { Text(msg) }
        }
    }

    // MARK: - 训练主界面

    private var trainingUI: some View {
        ZStack {
            AppGradient.soft.ignoresSafeArea()

            // 相机常开：进入训练页即显示实时画面，便于立即看到人体姿态。
            if viewModel.cameraManager.isRunning {
                CameraPreviewRepresentable(previewLayer: viewModel.cameraManager.previewLayer)
                    .ignoresSafeArea()

                // 叠加层与预览层使用同一坐标系（全屏，含安全区外），
                // 否则骨架会整体偏移，视觉上「检测不准」。
                GeometryReader { _ in
                    if let joints = viewModel.joints {
                        SkeletonOverlayView(joints: joints,
                                            previewLayer: viewModel.cameraManager.previewLayer,
                                            highlighted: highlightedKeypoints)
                        AngleOverlayView(joints: joints,
                                         config: viewModel.selectedExercise,
                                         angle: viewModel.displayAngle,
                                         previewLayer: viewModel.cameraManager.previewLayer)
                    }
                }
                .ignoresSafeArea()
            } else {
                // 相机尚未就绪：明确提示，并提供手动触发权限/重试的入口。
                cameraStartingView
            }

            VStack(spacing: 0) {
                topBar
                if viewModel.cameraManager.isRunning && viewModel.joints == nil {
                    recognizingPill
                }
                Spacer()
                countDisplay
                Spacer()
                bottomDock
            }
            .padding(.top, 8)
        }
    }

    /// 相机启动中 / 等待授权时的提示视图。
    private var cameraStartingView: some View {
        VStack(spacing: 16) {
            ProgressView().tint(Theme.primary)
            Text("正在开启相机，需要您的授权…")
                .font(.subhead)
                .foregroundStyle(Theme.textSecondary)
            Button {
                viewModel.activateCamera()
            } label: {
                Text("重新开启相机")
                    .font(.subhead)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(AppGradient.primary, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }

    /// 无可用摄像头（例如模拟器）时的提示视图。
    private var unavailableView: some View {
        ZStack {
            AppGradient.soft.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "video.slash.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(Theme.primary)
                Text("未检测到可用摄像头")
                    .font(.titleMedium)
                    .foregroundStyle(Theme.textPrimary)
                Text("摄像头与动作识别需要真机支持，请使用 iPhone 等真机运行本应用。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                PrimaryButton(title: "重试", icon: "arrow.clockwise") {
                    viewModel.retryCamera()
                }
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(Theme.secondaryBackground,
                        in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .padding()
        }
    }

    /// 当前动作参与角度计算的关键点（用于骨骼叠加高亮）。
    private var highlightedKeypoints: [Int] {
        let kp = viewModel.selectedExercise.keypoints
        return kp.left + kp.right
    }

    // MARK: - 顶部：动作选择 chip 条

    private var topBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.exercises) { ex in
                    Chip(title: ex.localizedName,
                         icon: ex.iconName,
                         isSelected: viewModel.selectedExercise.id == ex.id) {
                        viewModel.select(ex)
                    }
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 12)
    }

    private var recognizingPill: some View {
        HStack(spacing: 6) {
            ProgressView().scaleEffect(0.7).tint(.white)
            Text("正在识别姿态…").font(.footnote).foregroundStyle(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Capsule().fill(.black.opacity(0.4)))
        .padding(.top, 4)
    }

    // MARK: - 中部：计数 + 阶段

    private var countDisplay: some View {
        VStack(spacing: 6) {
            Text(viewModel.stage.label)
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Capsule().fill(.black.opacity(0.35)))
            Text("\(viewModel.count)")
                .font(.system(size: 88, weight: .heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: viewModel.count)
            Text("次")
                .font(.titleMedium)
                .foregroundStyle(.white.opacity(0.9))
        }
    }

    // MARK: - 底部：控制坞

    private var bottomDock: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                IconButton(systemImage: "arrow.triangle.2.circlepath",
                           action: { viewModel.switchCamera() })
                IconButton(systemImage: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill",
                           active: soundEnabled,
                           action: { soundEnabled.toggle() })
                Spacer()
                IconButton(systemImage: "arrow.counterclockwise",
                           action: { viewModel.resetCounter() })
            }

            HStack(spacing: 22) {
                IconButton(systemImage: "minus",
                           action: { viewModel.adjustCount(-1) })
                startStopButton
                IconButton(systemImage: "plus",
                           action: { viewModel.adjustCount(1) })
            }

            PrimaryButton(title: "保存本次训练",
                          icon: "checkmark",
                          action: { viewModel.confirmAndSave() })
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private var startStopButton: some View {
        Button {
            if viewModel.isRunning { viewModel.stop() } else { viewModel.start() }
        } label: {
            ZStack {
                Circle()
                    .fill(viewModel.isRunning ? AnyShapeStyle(Color.white) : AnyShapeStyle(AppGradient.primary))
                    .frame(width: 78, height: 78)
                    .shadow(color: viewModel.isRunning ? .clear : Theme.primary.opacity(0.4),
                            radius: 12, y: 5)
                Image(systemName: viewModel.isRunning ? "stop.fill" : "play.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(viewModel.isRunning ? Theme.primary : .white)
            }
        }
        .buttonStyle(.plain)
        .disabled(!viewModel.cameraManager.isRunning)
        .accessibilityLabel(viewModel.isRunning ? "暂停计数" : "开始计数")
    }

    // MARK: - 相机未授权占位

    private var permissionView: some View {
        ZStack {
            AppGradient.soft.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(Theme.primary)
                Text("需要相机权限")
                    .font(.titleMedium).foregroundStyle(Theme.textPrimary)
                Text("相机权限当前未开启。请前往系统设置允许「gym-helper」使用相机，然后返回本页面重试。")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                PrimaryButton(title: "前往设置开启相机", icon: "gearshape.fill") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button {
                    viewModel.retryCamera()
                } label: {
                    Text("我已开启，重新检测")
                        .font(.subhead)
                        .foregroundStyle(Theme.primary)
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(Theme.secondaryBackground,
                        in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .padding()
        }
    }
}
