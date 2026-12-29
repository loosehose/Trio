import CoreHaptics
import UIKit

/// Centralized haptic feedback helper calibrated for crisp tactile response
/// across standard iPhones and the thinner iPhone Duo chassis.
///
/// Uses Core Haptics (`CHHapticEngine`) for multi-pulse confirmation/warning
/// envelopes and falls back gracefully to `UIFeedbackGenerator` whenever the
/// hardware doesn't support Core Haptics or the engine is temporarily unavailable.
@MainActor enum TrioHaptics {
    private static var engine: CHHapticEngine?
    private static let selectionGenerator = UISelectionFeedbackGenerator()
    private static let lightImpactGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let rigidImpactGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private static let softImpactGenerator = UIImpactFeedbackGenerator(style: .soft)
    private static let notificationGenerator = UINotificationFeedbackGenerator()

    private static var supportsCoreHaptics: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    private static func ensureEngine() -> CHHapticEngine? {
        guard supportsCoreHaptics else { return nil }
        if let engine {
            try? engine.start()
            return engine
        }
        do {
            let created = try CHHapticEngine()
            created.playsHapticsOnly = true
            created.isAutoShutdownEnabled = true
            created.resetHandler = {
                Task { @MainActor in
                    try? Self.engine?.start()
                }
            }
            created.stoppedHandler = { _ in }
            try created.start()
            engine = created
            return created
        } catch {
            return nil
        }
    }

    private static func playPattern(_ events: [CHHapticEvent], fallback: () -> Void) {
        guard let engine = ensureEngine() else {
            fallback()
            return
        }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            fallback()
        }
    }

    /// Crisp selection tick for pills, segmented controls, and steppers.
    static func selection() {
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }

    /// Light tactile tap for chrome buttons (`+` treatment button, alarm snooze, tab actions).
    static func lightTap() {
        lightImpactGenerator.impactOccurred(intensity: 0.85)
        lightImpactGenerator.prepare()
    }

    /// Crisp micro-detent for chart zoom preset changes and pinch limit boundaries.
    static func zoomDetent() {
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.72),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.88)
                ],
                relativeTime: 0
            )
        ]
        playPattern(events) {
            rigidImpactGenerator.impactOccurred(intensity: 0.75)
            rigidImpactGenerator.prepare()
        }
    }

    /// Subtle tactile cue when unfolding/folding adapts the layout across size classes.
    static func layoutTransition() {
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.45)
                ],
                relativeTime: 0
            )
        ]
        playPattern(events) {
            softImpactGenerator.impactOccurred(intensity: 0.65)
            softImpactGenerator.prepare()
        }
    }

    /// Distinct ascending double-pulse confirming a bolus/treatment enactment.
    static func bolusConfirm() {
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.70),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.65)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.92)
                ],
                relativeTime: 0.095
            )
        ]
        playPattern(events) {
            notificationGenerator.notificationOccurred(.success)
            notificationGenerator.prepare()
        }
    }

    /// Unmistakable warning pulse when a low-glucose or max-limit bolus warning appears.
    static func bolusWarning() {
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.95),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.95),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
                ],
                relativeTime: 0.11
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95)
                ],
                relativeTime: 0.22
            )
        ]
        playPattern(events) {
            notificationGenerator.notificationOccurred(.warning)
            notificationGenerator.prepare()
        }
    }

    /// Firm descending tap when cancelling an active bolus or adjustment.
    static func bolusCancel() {
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.90),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.80)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.35)
                ],
                relativeTime: 0.09
            )
        ]
        playPattern(events) {
            rigidImpactGenerator.impactOccurred(intensity: 0.9)
            rigidImpactGenerator.prepare()
        }
    }
}
