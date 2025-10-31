
// import Foundation
// import ARKit
// import Flutter

// class LiDARDistanceManager: NSObject, ARSessionDelegate, FlutterStreamHandler {
//     private var session: ARSession!
//     private var configuration: ARWorldTrackingConfiguration!

//     private(set) var latestDistance: Float = -1.0
//     private var eventSink: FlutterEventSink? 
//     var hasLiDAR: Bool = false

//     override init() {
//         super.init()

//         if #available(iOS 14.0, *) {
//             guard ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) else {
//                 print("Scene depth not   on this device")
//                 return
//             }

//             session = ARSession()
//             session.delegate = self

//             configuration = ARWorldTrackingConfiguration()
//             configuration.frameSemantics = .sceneDepth

//             // DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
//             //     print("Starting ARSession...")
//             //     self.session.run(self.configuration)
//             // }
//         } else {
//             print(" sceneDepth needs ios 14.0+")
//         }
//     }

//     func session(_ session: ARSession, didUpdate frame: ARFrame) {
//         print(" didUpdate called timestamp: \(frame.timestamp)")
//         if #available(iOS 14.0, *) {
//             guard let sceneDepth = frame.sceneDepth else {
//                 print("no object in sight")
//                 return
//             }

//             let depthMap = sceneDepth.depthMap
//             CVPixelBufferLockBaseAddress(depthMap, .readOnly)

//             let width = CVPixelBufferGetWidth(depthMap)
//             let height = CVPixelBufferGetHeight(depthMap)
//             guard let baseAddress = CVPixelBufferGetBaseAddress(depthMap) else {
                
//                 CVPixelBufferUnlockBaseAddress(depthMap, .readOnly)
//                 return
//             }

//             let floatbuffer = baseAddress.assumingMemoryBound(to: Float32.self)
//             var minDistance: Float = .greatestFiniteMagnitude
//             var validpoints = 0

//             for y in 0..<height {
//                 for x in 0..<width {
//                     let index = y * width + x
//                     let depth = floatbuffer[index]

//                     if depth.isNormal && depth > 0 {
//                         minDistance = min(minDistance, depth)
//                         validpoints += 1
//                     }
//                 }
//             }

//             CVPixelBufferUnlockBaseAddress(depthMap, .readOnly)

//             if validpoints == 0 {
//                 print("no distance points found")
//                 return
//             }

//             if minDistance < .greatestFiniteMagnitude {
//                 latestDistance = minDistance
//                 print("closest distance: \(minDistance) meters")

        
//                 if let sink = self.eventSink {
//                     sink(Double(minDistance))
//                 }
//             } else {
//                 print("no real distance detected")
//             }
//         }
//     }

//     // FlutterStreamHandler methods
//     func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
//         print("flutter started getting distance reading")
//         self.eventSink = events
//         return nil
//     }

//     func onCancel(withArguments arguments: Any?) -> FlutterError? {
//         print("flutter canceled the distance funct")
//         self.eventSink = nil
//         return nil
//     }
//     func startScanning() {
//     if #available(iOS 14.0, *) {
        
//         configuration.frameSemantics.insert(.sceneDepth)
        
  
//         session.run(configuration,
//                     options: [.resetTracking, .removeExistingAnchors])
//         print(" LiDAR scanning started")
//     }
// }

// func stopScanning() {
//     session.pause()
//     print("LiDAR scanning paused")
// }
// func getDistance(completion: @escaping (Float) -> Void) {
//     completion(latestDistance)
// }

// }




import Foundation
import ARKit
import Flutter

class LiDARDistanceManager: NSObject, ARSessionDelegate, FlutterStreamHandler {
    private var session: ARSession?
    private var configuration: ARWorldTrackingConfiguration?

    private(set) var latestDistance: Float = -1.0
    private var eventSink: FlutterEventSink?
    private(set) var hasLiDAR: Bool = false

    override init() {
        super.init()

        if #available(iOS 14.0, *),
           ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            hasLiDAR = true

            session = ARSession()
            session!.delegate = self

            configuration = ARWorldTrackingConfiguration()
            configuration!.frameSemantics = .sceneDepth
        } else {
            print("LiDAR not available ")
        }
    }



    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        print(" didUpdate called timestamp: \(frame.timestamp)")

        guard hasLiDAR, #available(iOS 14.0, *),
              let sceneDepth = frame.sceneDepth
        else {
            return
        }

        let depthMap = sceneDepth.depthMap
        CVPixelBufferLockBaseAddress(depthMap, .readOnly)

        let width = CVPixelBufferGetWidth(depthMap)
        let height = CVPixelBufferGetHeight(depthMap)
        guard let baseAddress = CVPixelBufferGetBaseAddress(depthMap) else {
            CVPixelBufferUnlockBaseAddress(depthMap, .readOnly)
            return
        }

        let floatBuffer = baseAddress.assumingMemoryBound(to: Float32.self)
        var minDistance: Float = .greatestFiniteMagnitude
        var validPoints = 0

        for y in 0..<height {
            for x in 0..<width {
                let index = y * width + x
                let depth = floatBuffer[index]
                if depth.isNormal && depth > 0 {
                    minDistance = min(minDistance, depth)
                    validPoints += 1
                }
            }
        }

        CVPixelBufferUnlockBaseAddress(depthMap, .readOnly)

        guard validPoints > 0, minDistance < .greatestFiniteMagnitude else {
            return
        }

        latestDistance = minDistance
        print("Closest distance: \(minDistance) meters")

        eventSink?(Double(minDistance))
    }

    

    func onListen(withArguments _: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        guard hasLiDAR else {
            return FlutterError(code: "UNAVAILABLE",
                                message: "LiDAR not supported on this device",
                                details: nil)
        }
        eventSink = events
        return nil
    }

    func onCancel(withArguments _: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }

    // MARK: - Control Methods

    func startScanning() {
        guard hasLiDAR,
              #available(iOS 14.0, *),
              let session = session,
              let config = configuration
        else {
            print("Cannot start scanning: LiDAR not supported or not configured.")
            return
        }
        config.frameSemantics.insert(.sceneDepth)
        session.run(config, options: [.resetTracking, .removeExistingAnchors])
        print("LiDAR scanning start")
    }

    func stopScanning() {
        guard let session = session else {
            print("stopScanning called but no sesh")
            return
        }
        session.pause()
        print("LiDAR scanning paused")
    }

    func getDistance(completion: @escaping (Float) -> Void) {
        guard hasLiDAR else {
            completion(-1)
            return
        }
        completion(latestDistance)
    }
}

