



import UIKit
import Flutter
import ARKit  

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var lidarManager: LiDARDistanceManager?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    let controller: FlutterViewController = window?.rootViewController as! FlutterViewController
    
    let distanceChannel = FlutterMethodChannel(
      name: "com.yourdomain.lidar/distance",
      binaryMessenger: controller.binaryMessenger
    )

    let streamChannel = FlutterEventChannel(  
      name: "com.yourdomain.lidar/stream",
      binaryMessenger: controller.binaryMessenger
    )

    self.lidarManager = LiDARDistanceManager()

    distanceChannel.setMethodCallHandler({ [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard let self = self else {
        result(FlutterError(code: "INTERNAL_ERROR", message: "Self  nil err", details: nil))
        return
      }

      switch call.method {
      case "getDistance":
        self.lidarManager?.getDistance(completion: { distance in
          if distance >= 0 {
            result(distance)
          } else {
            result(FlutterError(code: "UNAVAILABLE", message: "no distance", details: nil))
          }
        })

      case "startLiDAR":
        self.lidarManager?.startScanning()
        result(nil)

      case "stopLiDAR":
        self.lidarManager?.stopScanning()
        result(nil)

      default:
        result(FlutterMethodNotImplemented)
      }
    })

    streamChannel.setStreamHandler(self.lidarManager)  

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
