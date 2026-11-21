import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let keepAlive = ViewerKeepAlive()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VincereNativeChannels") {
      registerNativeChannels(messenger: registrar.messenger())
    }
  }

  /// The Android build implements these channels in Kotlin (MainActivity). On iOS the Viewer needs
  /// the same three: clip thumbnails, joining clips into one video and keeping the link alive with
  /// the screen locked. Overlay burning / trimming / the Camera role stay Android-only: the Dart
  /// side falls back to the unmodified clip when a method answers `unsupported`.
  private func registerNativeChannels(messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "vincere_handball/clip_thumbnail", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        guard call.method == "generate",
          let args = call.arguments as? [String: Any],
          let video = args["videoPath"] as? String,
          let output = args["outputPath"] as? String
        else { return result(FlutterMethodNotImplemented) }
        ClipMedia.thumbnail(videoPath: video, outputPath: output, result: result)
      }

    FlutterMethodChannel(name: "instant_replay/export", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "concat":
          guard let args = call.arguments as? [String: Any],
            let inputs = args["inputs"] as? [String],
            let output = args["output"] as? String
          else { return result(FlutterError(code: "bad_args", message: "inputs/output required", details: nil)) }
          ClipMedia.concat(inputs: inputs, output: output, result: result)
        default:
          // overlay, trimAnnotate: Android-only pipelines.
          result(FlutterError(code: "unsupported", message: "\(call.method) is not available on iOS", details: nil))
        }
      }

    let keepAlive = self.keepAlive
    FlutterMethodChannel(name: "vincerehandball/keepalive", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "start": result(keepAlive.start())
        case "stop":
          keepAlive.stop()
          result(nil)
        case "isIgnoringBatteryOptimizations": result(true)
        case "openBatterySettings": result(false)
        default: result(FlutterMethodNotImplemented)
        }
      }
  }
}

/// Keeps the coach's link and live-view buffer running with the screen locked or the app in the
/// background: a silent, looping audio session (UIBackgroundModes `audio`) plus a background task
/// to cover the moment the app is sent to the background. Mixes with other audio, so it never
/// interrupts music or calls.
final class ViewerKeepAlive {
  private var engine: AVAudioEngine?
  private var player: AVAudioPlayerNode?
  private var task: UIBackgroundTaskIdentifier = .invalid
  private var observers: [NSObjectProtocol] = []

  func start() -> Bool {
    if engine != nil { return true }
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
      try session.setActive(true)
      let engine = AVAudioEngine()
      let player = AVAudioPlayerNode()
      engine.attach(player)
      let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
      engine.connect(player, to: engine.mainMixerNode, format: format)
      let frames: AVAudioFrameCount = 44100
      guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return false }
      buffer.frameLength = frames  // zero-filled: silence
      engine.mainMixerNode.outputVolume = 0
      try engine.start()
      player.scheduleBuffer(buffer, at: nil, options: .loops)
      player.play()
      self.engine = engine
      self.player = player
      observe(session)
      beginTask()
      return true
    } catch {
      NSLog("ViewerKeepAlive.start failed: \(error)")
      return false
    }
  }

  func stop() {
    player?.stop()
    engine?.stop()
    player = nil
    engine = nil
    observers.forEach { NotificationCenter.default.removeObserver($0) }
    observers = []
    endTask()
    try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
  }

  private func observe(_ session: AVAudioSession) {
    let center = NotificationCenter.default
    // A call or Siri interrupts the session: resume when it ends.
    observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: .main) {
      [weak self] note in
      guard let self, let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
        AVAudioSession.InterruptionType(rawValue: raw) == .ended
      else { return }
      try? session.setActive(true)
      if self.engine?.isRunning == false { try? self.engine?.start() }
      self.player?.play()
    })
    observers.append(center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) {
      [weak self] _ in self?.beginTask()
    })
  }

  private func beginTask() {
    endTask()
    task = UIApplication.shared.beginBackgroundTask(withName: "VincereViewerLink") { [weak self] in self?.endTask() }
  }

  private func endTask() {
    if task != .invalid {
      UIApplication.shared.endBackgroundTask(task)
      task = .invalid
    }
  }
}

enum ClipMedia {
  static func thumbnail(videoPath: String, outputPath: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .utility).async {
      let asset = AVURLAsset(url: URL(fileURLWithPath: videoPath))
      let generator = AVAssetImageGenerator(asset: asset)
      generator.appliesPreferredTrackTransform = true
      generator.maximumSize = CGSize(width: 640, height: 640)
      let seconds = min(max(asset.duration.seconds * 0.1, 0), 1.0)
      do {
        let cg = try generator.copyCGImage(at: CMTime(seconds: seconds, preferredTimescale: 600), actualTime: nil)
        guard let data = UIImage(cgImage: cg).jpegData(compressionQuality: 0.8) else {
          throw NSError(domain: "thumb", code: 1)
        }
        try data.write(to: URL(fileURLWithPath: outputPath), options: .atomic)
        DispatchQueue.main.async { result(outputPath) }
      } catch {
        DispatchQueue.main.async { result(FlutterError(code: "thumbnail_failed", message: "\(error)", details: nil)) }
      }
    }
  }

  /// Joins [inputs] one after another into an MP4 (video + audio tracks, honouring orientation).
  static func concat(inputs: [String], output: String, result: @escaping FlutterResult) {
    let composition = AVMutableComposition()
    guard let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { return result(FlutterError(code: "concat_failed", message: "no video track", details: nil)) }
    let audioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    var cursor = CMTime.zero
    var transform: CGAffineTransform?
    for path in inputs {
      let asset = AVURLAsset(url: URL(fileURLWithPath: path))
      guard let source = asset.tracks(withMediaType: .video).first else { continue }
      let range = CMTimeRange(start: .zero, duration: asset.duration)
      do {
        try videoTrack.insertTimeRange(range, of: source, at: cursor)
        if let audio = asset.tracks(withMediaType: .audio).first { try audioTrack?.insertTimeRange(range, of: audio, at: cursor) }
      } catch {
        return result(FlutterError(code: "concat_failed", message: "\(error)", details: nil))
      }
      if transform == nil { transform = source.preferredTransform }
      cursor = CMTimeAdd(cursor, asset.duration)
    }
    if cursor == .zero { return result(FlutterError(code: "concat_failed", message: "no input clips", details: nil)) }
    videoTrack.preferredTransform = transform ?? .identity
    try? FileManager.default.removeItem(atPath: output)
    guard let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
      return result(FlutterError(code: "concat_failed", message: "cannot create export session", details: nil))
    }
    export.outputURL = URL(fileURLWithPath: output)
    export.outputFileType = .mp4
    export.shouldOptimizeForNetworkUse = true
    export.exportAsynchronously {
      DispatchQueue.main.async {
        if export.status == .completed {
          result(nil)
        } else {
          result(FlutterError(code: "concat_failed", message: export.error?.localizedDescription ?? "export failed", details: nil))
        }
      }
    }
  }
}
