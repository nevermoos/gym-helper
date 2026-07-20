import SwiftUI
import AVFoundation
import UIKit

struct TrackView: View {
    @StateObject private var viewModel = TrackViewModel()

    /// 相机是否已授权（用于占位引导）。
    private var cameraAuthorized: Bool {
        switch viewModel.cameraManager.authorizationStatus {
        case .authorized, .notDetermined:
            return true
        default:
            return false
        }
    }

    var body: some View {
        Group {
            if cameraAuthorized {
                trainingUI
            } else {
                permissionView
            }
        }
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

            if viewModel.isRunning {
                CameraPreviewRepresentable(session: viewModel.cameraManager.session)
                    .ignoresSafeArea()
                GeometryReader { geo in
                    if let joints = viewModel.joints {
                        PoseOverlay(joints: joints,
                                    angle: viewModel.displayAngle,
                                    size: geo.size,
                                    isLeg: viewModel.selectedExercise.isLegExercise)
                    }
                }
            }

            VStack(spacing: 0) {
                topBar
                if viewModel.isRunning && viewModel.joints == nil {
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
                IconButton(systemImage: viewModel.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill",
                           active: viewModel.soundEnabled,
                           action: { viewModel.soundEnabled.toggle() })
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
                    .fill(viewModel.isRunning ? Color.white : AnyShapeStyle(AppGradient.primary))
                    .frame(width: 78, height: 78)
                    .shadow(color: viewModel.isRunning ? .clear : Theme.primary.opacity(0.4),
                            radius: 12, y: 5)
                Image(systemName: viewModel.isRunning ? "stop.fill" : "play.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(viewModel.isRunning ? Theme.primary : .white)
            }
        }
        .buttonStyle(.plain)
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
                Text("开启相机后，使用前置或后置摄像头实时识别你的动作并自动计数。")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                PrimaryButton(title: "前往设置开启相机", icon: "gearshape.fill") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(Theme.secondaryBackground,
                        in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .padding()
        }
    }
}
