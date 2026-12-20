import CoreLocation
import CoreMotion
import Flutter
import UIKit
import simd

/// Streams compass headings to Flutter.
///
/// Location heading updates and device motion run only while Dart listens to the event
/// channel.
public class FlutterCompassPlusPlugin: NSObject, FlutterPlugin, FlutterStreamHandler,
    CLLocationManagerDelegate
{
    static let eventChannelName = "agent44.ai/flutter_compass_plus/events"
    static let methodChannelName = "agent44.ai/flutter_compass_plus/methods"

    private var eventSink: FlutterEventSink?
    private lazy var location: CLLocationManager = {
        let manager = CLLocationManager()
        manager.delegate = self
        manager.headingFilter = kCLHeadingFilterNone
        return manager
    }()
    private let motion = CMMotionManager()
    private var updateInterval: TimeInterval = 0.032
    private var lastSentAt: TimeInterval = 0

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = FlutterCompassPlusPlugin()
        let events = FlutterEventChannel(
            name: eventChannelName, binaryMessenger: registrar.messenger())
        events.setStreamHandler(instance)
        let methods = FlutterMethodChannel(
            name: methodChannelName, binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(instance, channel: methods)
    }

    // MARK: Methods

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "isAvailable":
            result(CLLocationManager.headingAvailable())
        case "setUpdateInterval":
            guard let ms = call.arguments as? NSNumber, ms.intValue >= 0 else {
                result(
                    FlutterError(
                        code: "INVALID_ARGUMENT",
                        message: "Interval must be a non-negative number of ms", details: nil))
                return
            }
            updateInterval = ms.doubleValue / 1000.0
            if motion.isDeviceMotionActive {
                motion.deviceMotionUpdateInterval = motionInterval
            }
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: Stream

    public func onListen(
        withArguments arguments: Any?, eventSink: @escaping FlutterEventSink
    ) -> FlutterError? {
        self.eventSink = eventSink
        guard CLLocationManager.headingAvailable() else {
            // No magnetometer: one null reading, which Dart turns into a heading of null.
            eventSink(nil)
            return nil
        }
        lastSentAt = 0
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = motionInterval
            motion.startDeviceMotionUpdates(using: .xMagneticNorthZVertical)
        }
        location.startUpdatingHeading()
        // Send the last known heading straight away, so a phone lying still on a table
        // still gets a first reading.
        if let heading = location.heading {
            send(heading, force: true)
        }
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        location.stopUpdatingHeading()
        motion.stopDeviceMotionUpdates()
        return nil
    }

    // MARK: CLLocationManagerDelegate

    public func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        send(newHeading, force: false)
    }

    // MARK: Helpers

    private var motionInterval: TimeInterval {
        return max(1.0 / 60.0, min(updateInterval, 0.2))
    }

    private func send(_ heading: CLHeading, force: Bool) {
        guard let sink = eventSink else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if !force && now - lastSentAt < updateInterval { return }

        // trueHeading is negative when it can't be worked out, for example without
        // location permission. Fall back to the magnetic heading rather than sending -1.
        let base = heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading
        guard base.isFinite, base >= 0 else { return }
        let headingForUI = normalize(base + orientationOffset())

        var headingForCameraMode = headingForUI
        if let attitude = motion.deviceMotion?.attitude {
            if let camera = cameraHeading(attitude.rotationMatrix) {
                // Device motion is relative to magnetic north. Shift it by the same amount
                // as the CLHeading so both values use the same north.
                headingForCameraMode = normalize(camera + (base - heading.magneticHeading))
            }
        }

        let accuracy = heading.headingAccuracy
        lastSentAt = now
        sink([
            headingForUI,
            headingForCameraMode,
            accuracy >= 0 ? accuracy : -1,
            accuracy < 0 ? 1.0 : 0.0,
        ])
    }

    /// Heading of the back of the device, in degrees from magnetic north.
    private func cameraHeading(_ m: CMRotationMatrix) -> Double? {
        // Re-map the device orientation matrix so that the Z axis (out of the back of the
        // device) reads -90 degrees off magnetic north. Rotation matrices use positive
        // angles for counter-clockwise rotation.
        let r1 = double3x3(rows: [
            simd_double3(0, 0, 1),
            simd_double3(0, 1, 0),
            simd_double3(-1, 0, 0),
        ])  // -90 around the Y axis
        let r2 = double3x3(rows: [
            simd_double3(0, -1, 0),
            simd_double3(1, 0, 0),
            simd_double3(0, 0, 1),
        ])  // -90 around the Z axis
        let r = double3x3(rows: [
            simd_double3(m.m11, m.m12, m.m13),
            simd_double3(m.m21, m.m22, m.m23),
            simd_double3(m.m31, m.m32, m.m33),
        ])
        let t = r2 * r1 * r
        let yaw = atan2(t[0, 1], t[1, 1]) + Double.pi / 2
        let degrees = yaw * 180.0 / Double.pi
        return degrees.isFinite ? normalize(degrees) : nil
    }

    /// How far the screen is turned from portrait, so the heading follows the UI.
    private func orientationOffset() -> Double {
        switch interfaceOrientation() {
        case .portraitUpsideDown: return 180
        case .landscapeRight: return 90
        case .landscapeLeft: return -90
        default: return 0
        }
    }

    private func interfaceOrientation() -> UIInterfaceOrientation {
        if #available(iOS 13.0, *) {
            let scene = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first { $0.activationState == .foregroundActive }
                ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            if let scene = scene {
                return scene.interfaceOrientation
            }
        }
        return UIApplication.shared.statusBarOrientation
    }

    private func normalize(_ degrees: Double) -> Double {
        let wrapped = degrees.truncatingRemainder(dividingBy: 360)
        let positive = wrapped < 0 ? wrapped + 360 : wrapped
        return positive >= 360 ? 0 : positive
    }
}
