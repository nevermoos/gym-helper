import AudioToolbox
import Foundation

/// 计数音效（系统提示音，无需打包资源）。
final class SoundManager {
    static let shared = SoundManager()
    private init() {}

    /// 每次计数 +1 的提示音。
    func playCount() {
        AudioServicesPlaySystemSound(1104)
    }

    /// 每达成 10 次的里程碑提示音。
    func playMilestone() {
        AudioServicesPlaySystemSound(1111)
    }
}
