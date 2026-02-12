//
//  MultitouchManager.swift
//  MultitouchKit
//
//  Manages raw trackpad touch data using MultitouchSupport framework
//

import CoreGraphics
import Foundation
import CMultitouchSupport

// Swift wrapper for MTPoint
public struct TouchPoint {
    public let x: Float
    public let y: Float
}

public enum TouchState: UInt32 {
    case TouchStateNotTracking = 0
    case TouchStateStartInRange = 1
    case TouchStateHoverInRange = 2
    case TouchStateMakeTouch = 3
    case TouchStateTouching = 4
    case TouchStateBreakTouch = 5
    case TouchStateLingerInRange = 6
    case TouchStateOutOfRange = 7
}

// Swift wrapper for touch data
public struct TouchData {
    public let normalizedX: Float  // 0-1 range, 0=left, 1=right
    public let normalizedY: Float  // 0-1 range, 0=bottom, 1=top
    public let velocityX: Float
    public let velocityY: Float
    public let pressure: Float
    public let state: TouchState
    public let fingerID: Int32
    public let pathIndex: Int32

    // Convenience properties for 0-100 range
    public var percentX: Int {
        return Int(max(0, min(100, normalizedX * 100)))
    }

    public var percentY: Int {
        return Int(max(0, min(100, normalizedY * 100)))
    }

    // Determine if touch is on left or right side
    public var isLeftSide: Bool {
        return normalizedX < 0.5
    }

    public var sideDescription: String {
        return isLeftSide ? "LEFT" : "RIGHT"
    }
}

public class MultitouchManager {
    public static let shared = MultitouchManager()

    private var devices: [MTDeviceRef?] = []
    private var isMonitoring = false

    // Callback for touch events
    public var onTouchMove: ((TouchData) -> Void)?
    public var onMultiTouch: (([TouchData]) -> Void)?

    private init() {}

    deinit {
        stopMonitoring()
    }

    public func startMonitoring(onTouchMove: ((TouchData) -> Void)? = nil, onMultiTouch: (([TouchData]) -> Void)? = nil) {
        guard !isMonitoring else {
            print("Multitouch monitoring already started")
            return
        }

        self.onTouchMove = onTouchMove
        self.onMultiTouch = onMultiTouch

        // Get list of all multitouch devices
        guard let deviceListUnmanaged = MTDeviceCreateList() else {
            print("Failed to get multitouch device list")
            return
        }

        let deviceListCF = deviceListUnmanaged.takeRetainedValue()
        let deviceCount = CFArrayGetCount(deviceListCF)

        print("Found \(deviceCount) multitouch device(s)")

        // Register callbacks for trackpad devices (exclude Magic Mouse)
        for i in 0..<deviceCount {
            guard let devicePtr = CFArrayGetValueAtIndex(deviceListCF, i) else { continue }
            let device = UnsafeMutableRawPointer(mutating: devicePtr) as MTDeviceRef
            var familyID: Int32 = 0
            MTDeviceGetFamilyID(device, &familyID)

            // Filter: familyID >= 98 excludes older devices
            // familyID 112/113 are Magic Mouse 1&2
            if familyID >= 98 && familyID != 112 && familyID != 113 {
                print("Starting device with familyID: \(familyID)")

                // Create retained pointer to self for callback context
                let context = Unmanaged.passUnretained(self).toOpaque()

                // Register callback with context
                MTRegisterContactFrameCallbackWithRefcon(
                    device,
                    touchCallback,
                    context
                )

                // Start the device
                let result = MTDeviceStart(device, 0)
                if result == 0 {
                    devices.append(device)
                    print("✓ Started trackpad device (familyID: \(familyID))")
                } else {
                    print("✗ Failed to start device: \(result)")
                }
            }
        }

        isMonitoring = !devices.isEmpty

        if isMonitoring {
            print("✓ Multitouch monitoring started with \(devices.count) device(s)")
        } else {
            print("✗ No trackpad devices found")
        }
    }

    public func stopMonitoring() {
        guard isMonitoring else {
            print("Multitouch monitoring not started")
            return
        }

        // Stop and release all devices
        for device in devices {
            MTDeviceStop(device)
            MTUnregisterContactFrameCallback(device, touchCallback)
        }

        devices.removeAll()
        isMonitoring = false
        onTouchMove = nil
        onMultiTouch = nil

        print("✓ Multitouch monitoring stopped")
    }

    // Internal method to process touch data
    fileprivate func processTouches(_ touches: [MTTouch], count: Int) {
        guard count > 0 else { return }

        // Convert C structs to Swift structs
        var touchDataArray: [TouchData] = []

        for i in 0..<count {
            let touch = touches[i]

            // Extract normalized position (0-1 range)
            let normX = touch.normalizedVector.position.x
            // Invert Y axis: MultitouchSupport has 0 at bottom, we want 0 at top
            let normY = 1.0 - touch.normalizedVector.position.y

            let touchData = TouchData(
                normalizedX: normX,
                normalizedY: normY,
                velocityX: touch.normalizedVector.velocity.x,
                velocityY: touch.normalizedVector.velocity.y,
                pressure: touch.pressure,
                state: TouchState(rawValue: touch.state)!,
                fingerID: touch.fingerID,
                pathIndex: touch.pathIndex
            )

            touchDataArray.append(touchData)
        }

        // Call appropriate callback
        if count == 1 {
            // Single finger touch
            onTouchMove?(touchDataArray[0])
        } else {
            // Multi-finger touch
            onMultiTouch?(touchDataArray)
        }
    }
}

// C callback function - must be top-level function with @convention(c)
private let touchCallback: MTContactCallbackFunction = { device, touches, numTouches, timestamp, frame, refcon in
    guard let refcon = refcon, let touches = touches else { return }

    // Convert refcon back to MultitouchManager instance
    let manager = Unmanaged<MultitouchManager>.fromOpaque(refcon).takeUnretainedValue()

    // Convert unsafe pointer to array
    let touchArray = Array(UnsafeBufferPointer(start: touches, count: numTouches))

    // Process touches on main thread
    DispatchQueue.main.async {
        manager.processTouches(touchArray, count: numTouches)
    }
}
