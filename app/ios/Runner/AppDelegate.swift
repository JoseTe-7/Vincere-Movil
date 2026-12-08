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

  /// Viewer media channels use AVFoundation on iOS. Camera capture and YouTube extraction are
  /// intentionally still gated until their Android-native plugins have iOS implementations.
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
        guard let args = call.arguments as? [String: Any] else {
          return result(FlutterError(code: "bad_args", message: "Faltan los argumentos de exportación", details: nil))
        }
        switch call.method {
        case "concat":
          guard let inputs = args["inputs"] as? [String], let output = args["output"] as? String else {
            return result(FlutterError(code: "bad_args", message: "inputs/output required", details: nil))
          }
          ClipMedia.concat(inputs: inputs, output: output, result: result)
        case "overlay":
          guard let input = args["input"] as? String, let output = args["output"] as? String else {
            return result(FlutterError(code: "bad_args", message: "input/output required", details: nil))
          }
          let tags = (args["tags"] as? [[String: Any]] ?? []).compactMap { item -> ClipMedia.Label? in
            guard let name = item["name"] as? String else { return nil }
            return ClipMedia.Label(name: name, color: (item["color"] as? NSNumber)?.intValue ?? 0xff777777)
          }
          ClipMedia.overlay(
            input: input,
            output: output,
            title: args["title"] as? String ?? "",
            tags: tags,
            introVideos: args["introVideos"] as? [String] ?? [],
            introSlides: args["introSlides"] as? [[String: Any]] ?? [],
            notes: args["notes"] as? String ?? "",
            notesAfterClip: args["notesAfterClip"] as? Bool ?? false,
            showTitle: args["showTitle"] as? Bool ?? true,
            showTags: args["showTags"] as? Bool ?? true,
            includeWatermark: args["includeWatermark"] as? Bool ?? true,
            notesTemplate: args["notesTemplate"] as? String ?? "tactical_board",
            notesBackgroundColor: (args["notesBackgroundColor"] as? NSNumber)?.intValue ?? Int(0xff071426),
            notesAccentColor: (args["notesAccentColor"] as? NSNumber)?.intValue ?? Int(0xff25c3e8),
            notesTextColor: (args["notesTextColor"] as? NSNumber)?.intValue ?? Int(0xffeaf2fa),
            notesBackgroundImagePath: args["notesBackgroundImagePath"] as? String,
            notesLogoPath: args["notesLogoPath"] as? String,
            result: result)
        case "trimAnnotate":
          guard let input = args["input"] as? String, let output = args["output"] as? String else {
            return result(FlutterError(code: "bad_args", message: "input/output required", details: nil))
          }
          let tags = (args["tags"] as? [[String: Any]] ?? []).compactMap { item -> ClipMedia.Label? in
            guard let name = item["name"] as? String else { return nil }
            return ClipMedia.Label(name: name, color: (item["color"] as? NSNumber)?.intValue ?? 0xff777777)
          }
          let strokes = (args["strokes"] as? [[String: Any]] ?? []).compactMap { item -> ClipMedia.Stroke? in
            let color = (item["color"] as? NSNumber)?.intValue ?? 0xffff0000
            let rawPoints = item["points"] as? [[NSNumber]] ?? []
            let points = rawPoints.compactMap { pair -> CGPoint? in
              guard pair.count >= 2 else { return nil }
              return CGPoint(x: CGFloat(pair[0].doubleValue), y: CGFloat(pair[1].doubleValue))
            }
            var stroke = ClipMedia.Stroke(color: color, points: points)
            if let width = (item["width"] as? NSNumber)?.doubleValue, width > 0 { stroke.width = CGFloat(width) }
            if let opacity = (item["opacity"] as? NSNumber)?.doubleValue { stroke.opacity = CGFloat(min(1, max(0, opacity))) }
            if let raw = item["track"] as? [Any] {
              let keys = raw.compactMap { entry -> ClipMedia.MotionTrack.Key? in
                guard let k = entry as? [NSNumber], k.count >= 3 else { return nil }
                return ClipMedia.MotionTrack.Key(t: k[0].int64Value, x: k[1].doubleValue, y: k[2].doubleValue)
              }
              let track = ClipMedia.MotionTrack(keys: keys)
              if !track.isEmpty { stroke.track = track }
            }
            if let anchor = item["anchor"] as? [NSNumber], anchor.count >= 2 {
              stroke.anchor = CGPoint(x: anchor[0].doubleValue, y: anchor[1].doubleValue)
            }
            stroke.startMs = (item["startMs"] as? NSNumber)?.int64Value ?? 0
            stroke.role = item["role"] as? String
            stroke.group = item["group"] as? String
            return points.isEmpty ? nil : stroke
          }
          var analysis: ClipMedia.Analysis?
          if let raw = args["analysis"] as? [String: Any] {
            var parsed = ClipMedia.Analysis()
            for case let m as [String: Any] in raw["speedSegments"] as? [Any] ?? [] {
              guard let s = (m["startMs"] as? NSNumber)?.int64Value, let e = (m["endMs"] as? NSNumber)?.int64Value,
                let r = (m["rate"] as? NSNumber)?.doubleValue, e > s, r > 0 else { continue }
              parsed.speedSegments.append(ClipMedia.SpeedSegment(startMs: s, endMs: e, rate: r))
            }
            for case let m as [String: Any] in raw["freezePoints"] as? [Any] ?? [] {
              guard let at = (m["atMs"] as? NSNumber)?.int64Value, let hold = (m["holdMs"] as? NSNumber)?.int64Value,
                hold > 0 else { continue }
              parsed.freezePoints.append(ClipMedia.FreezePoint(atMs: at, holdMs: hold))
            }
            analysis = parsed
          }
          ClipMedia.trimAnnotate(
            input: input,
            output: output,
            startMs: (args["startMs"] as? NSNumber)?.int64Value ?? 0,
            endMs: (args["endMs"] as? NSNumber)?.int64Value ?? 0,
            title: args["title"] as? String ?? "",
            tags: tags,
            strokes: strokes,
            includeWatermark: args["includeWatermark"] as? Bool ?? true,
            analysis: analysis,
            result: result)
        default:
          result(FlutterMethodNotImplemented)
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

