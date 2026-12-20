import UIKit
import AudioToolbox

/// 触觉与音效反馈（遵循设置里的开关）
enum Feedback {
    static var hapticOn = true
    static var soundOn = true

    static func tap() {
        if hapticOn {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }

    static func select() {
        if hapticOn {
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }

    static func success() {
        if hapticOn {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    static func warning() {
        if hapticOn {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }

    static func sound(_ id: SystemSoundID) {
        if soundOn {
            AudioServicesPlaySystemSound(id)
        }
    }

    static func lightUp() {
        success()
        sound(1104)
    }
}
