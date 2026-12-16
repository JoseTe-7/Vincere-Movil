import AVFoundation
import CoreImage
import CoreVideo
import Flutter
import UIKit

/// Native iOS implementation of the Viewer media channels. It deliberately uses AVFoundation
/// rather than an Android/Media3 or FFmpeg dependency so the export flow is available on iPhone.
enum ClipMedia {
  struct Label {
    let name: String
    let color: Int
  }

  /// When a stroke is shown, on the trimmed-clip axis R (before speed changes). Mirrors the Dart
  /// `telestratorVisible` rule and Android's `ClipEditExporter.Visibility`: a "window" shows for
  /// `startMs <= t < endMs` (t is the held frame during a freeze); a "freeze" shows only during the
  /// hold of the frame at `atMs`. A stroke without visibility is always shown (legacy payloads).
  struct Visibility: Hashable {
    let kind: String
    var startMs: Int64 = 0
    var endMs: Int64 = 0
    var atMs: Int64 = 0
  }

  static func isVisible(_ visibility: Visibility?, sourceMs: Int64, held: Bool) -> Bool {
    guard let visibility else { return true }
    switch visibility.kind {
    case "freeze": return held && sourceMs == visibility.atMs
    case "window": return sourceMs >= visibility.startMs && sourceMs < visibility.endMs
    default: return true
    }
  }

  struct Stroke {
    let color: Int
    let points: [CGPoint]
    /// Editor logical thickness (default 5); nil for legacy payloads.
    var width: CGFloat? = nil
    var opacity: CGFloat = 1
    // Dynamic telestrator (all optional; without them the stroke is static). `track` moves the
    // element, `startMs` is where the drawing's own time 0 sits on the trimmed clip's timeline,
    // `anchor` the position it was drawn at and `group` ties together the strokes of one element
    // (members without their own track follow the master's).
    var track: MotionTrack? = nil
    var startMs: Int64 = 0
    var anchor: CGPoint? = nil
    var role: String? = nil
    var group: String? = nil
    /// Temporal telestrator: nil = always visible.
    var visibility: Visibility? = nil
    /// Layer model (all optional): layer id, painting order (higher on top) and element kind.
    var layerId: String? = nil
    var z: Int = 0
    var kind: String? = nil
  }

  /// Bottom-to-top painting order of the layers; stable, so strokes of one layer keep their order.
  static func orderByZ(_ strokes: [Stroke]) -> [Stroke] {
    strokes.enumerated().sorted { ($0.element.z, $0.offset) < ($1.element.z, $1.offset) }.map { $0.element }
  }

  /// Position of an element over time. Mirrors the Dart `MotionTrack` (see its NATIVE CONTRACT) and
  /// Android's `ClipEditExporter.MotionTrack`: clamped outside the key range, linear below 4 keys,
  /// centripetal Catmull-Rom (alpha 0.5, Barry-Goldman form) from 4 keys, result clamped to 0..1.
  struct MotionTrack {
    struct Key { let t: Int64; let x: Double; let y: Double }
    let keys: [Key]

    init(keys input: [Key]) {
      let sorted = input
        .filter { $0.t >= 0 && $0.x.isFinite && $0.y.isFinite }
        .map { Key(t: $0.t, x: min(1, max(0, $0.x)), y: min(1, max(0, $0.y))) }
        .enumerated()
        .sorted { $0.element.t != $1.element.t ? $0.element.t < $1.element.t : $0.offset < $1.offset }
        .map { $0.element }
      var out: [Key] = []
      for k in sorted {
        if let last = out.last, last.t == k.t { out[out.count - 1] = k } else { out.append(k) }
      }
      keys = out
    }

    var isEmpty: Bool { keys.isEmpty }

    /// Position (x, y) in frame fractions at `tMs` of the element's own clock.
    func at(_ tMs: Int64) -> (x: Double, y: Double) {
      guard let first = keys.first, let last = keys.last else { return (0, 0) }
      if tMs <= first.t { return (first.x, first.y) }
      if tMs >= last.t { return (last.x, last.y) }
      var lo = 0
      var hi = keys.count - 1
      while hi - lo > 1 {
        let mid = (lo + hi) / 2
        if keys[mid].t <= tMs { lo = mid } else { hi = mid }
      }
      let a = keys[lo]
      let b = keys[hi]
      let u = Double(tMs - a.t) / Double(b.t - a.t)
      if keys.count < 4 { return (a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u) }
      let pa = (x: a.x, y: a.y)
      let pb = (x: b.x, y: b.y)
      let p0 = lo > 0 ? (x: keys[lo - 1].x, y: keys[lo - 1].y) : (x: 2 * a.x - b.x, y: 2 * a.y - b.y)
      let p3 = hi + 1 < keys.count ? (x: keys[hi + 1].x, y: keys[hi + 1].y) : (x: 2 * b.x - a.x, y: 2 * b.y - a.y)
      let r = MotionTrack.catmullRom(p0, pa, pb, p3, u)
      return (min(1, max(0, r.x)), min(1, max(0, r.y)))
    }

    private typealias P = (x: Double, y: Double)

    private static func knot(_ a: P, _ b: P) -> Double {
      max(hypot(b.x - a.x, b.y - a.y), 1e-6).squareRoot()
    }

    private static func catmullRom(_ p0: P, _ p1: P, _ p2: P, _ p3: P, _ u: Double) -> P {
      let k0 = 0.0
      let k1 = k0 + knot(p0, p1)
      let k2 = k1 + knot(p1, p2)
      let k3 = k2 + knot(p2, p3)
      let k = k1 + (k2 - k1) * u
      func mix(_ a: P, _ b: P, _ ka: Double, _ kb: Double) -> P {
        let wa = (kb - k) / (kb - ka)
        let wb = (k - ka) / (kb - ka)
        return (a.x * wa + b.x * wb, a.y * wa + b.y * wb)
      }
      let a1 = mix(p0, p1, k0, k1)
      let a2 = mix(p1, p2, k1, k2)
      let a3 = mix(p2, p3, k2, k3)
      let b1 = mix(a1, a2, k0, k2)
      let b2 = mix(a2, a3, k1, k3)
      return mix(b1, b2, k1, k2)
    }
  }

  /// What moves a group of strokes, and those strokes (drawn once into a transparent layer).
  private struct MovingElement {
    let track: MotionTrack
    let startMs: Int64
    let anchor: CGPoint
    var strokes: [Stroke]
  }

  /// Splits strokes into static ones and moving elements (own track, or the group master's).
  private static func splitMotion(_ strokes: [Stroke]) -> (fixed: [Stroke], moving: [MovingElement]) {
    var masters: [String: (track: MotionTrack, startMs: Int64, anchor: CGPoint)] = [:]
    func anchorOf(_ s: Stroke, _ t: MotionTrack) -> CGPoint {
      s.anchor ?? t.keys.first.map { CGPoint(x: $0.x, y: $0.y) } ?? .zero
    }
    for s in strokes {
      guard let t = s.track, !t.isEmpty, let g = s.group, masters[g] == nil else { continue }
      masters[g] = (t, s.startMs, anchorOf(s, t))
    }
    var staticStrokes: [Stroke] = []
    var order: [String] = []
    var moving: [String: MovingElement] = [:]
    for (index, s) in strokes.enumerated() {
      var key: String?
      var info: (track: MotionTrack, startMs: Int64, anchor: CGPoint)?
      if let t = s.track, !t.isEmpty {
        key = s.group ?? "solo-\(index)"
        info = (t, s.startMs, anchorOf(s, t))
      } else if let g = s.group, let m = masters[g] {
        key = g
        info = m
      }
      guard let key, let info else {
        staticStrokes.append(s)
        continue
      }
      if moving[key] == nil {
        // A group's master defines its motion even when a member without a track comes first.
        let m = s.group.flatMap { masters[$0] } ?? info
        moving[key] = MovingElement(track: m.track, startMs: m.startMs, anchor: m.anchor, strokes: [])
        order.append(key)
      }
      moving[key]?.strokes.append(s)
    }
    return (staticStrokes, order.compactMap { moving[$0] })
  }


  /// `visibility` entry of a stroke map (`window` with startMs/endMs, `freeze` with atMs).
  static func parseVisibility(_ v: [String: Any]?) -> Visibility? {
    guard let v else { return nil }
    if v["kind"] as? String == "window",
      let vs = (v["startMs"] as? NSNumber)?.int64Value, let ve = (v["endMs"] as? NSNumber)?.int64Value {
      return Visibility(kind: "window", startMs: vs, endMs: ve)
    }
    if v["kind"] as? String == "freeze", let at = (v["atMs"] as? NSNumber)?.int64Value {
      return Visibility(kind: "freeze", atMs: at)
    }
    return nil
  }

  /// One stroke map of the channel payload (colour, points, width, opacity, track, anchor, group,
  /// role). `startMs` is where the element's own clock starts (track `t` is relative to it).
  /// Returns nil for a stroke without points. Mirrors Android's `TelestratorPayload.parseStroke`.
  static func parseStroke(
    _ item: [String: Any], startMs: Int64, visibility: Visibility?,
    layerId: String? = nil, z: Int? = nil, kind: String? = nil
  ) -> Stroke? {
    let color = (item["color"] as? NSNumber)?.intValue ?? 0xffff0000
    var points: [CGPoint] = []
    for entry in item["points"] as? [Any] ?? [] {
      guard let pair = entry as? [Any], pair.count >= 2,
        let x = (pair[0] as? NSNumber)?.doubleValue, let y = (pair[1] as? NSNumber)?.doubleValue
      else { continue }
      points.append(CGPoint(x: min(1, max(0, x)), y: min(1, max(0, y))))
    }
    guard !points.isEmpty else { return nil }
    var stroke = Stroke(color: color, points: points)
    if let width = (item["width"] as? NSNumber)?.doubleValue, width > 0 { stroke.width = CGFloat(width) }
    if let opacity = (item["opacity"] as? NSNumber)?.doubleValue { stroke.opacity = CGFloat(min(1, max(0, opacity))) }
    var keys: [MotionTrack.Key] = []
    for entry in item["track"] as? [Any] ?? [] {
      guard let k = entry as? [Any], k.count >= 3,
        let t = (k[0] as? NSNumber)?.int64Value, let x = (k[1] as? NSNumber)?.doubleValue,
        let y = (k[2] as? NSNumber)?.doubleValue
      else { continue }
      keys.append(MotionTrack.Key(t: t, x: x, y: y))
    }
    let track = MotionTrack(keys: keys)
    if !track.isEmpty { stroke.track = track }
    if let a = item["anchor"] as? [Any], a.count >= 2,
      let ax = (a[0] as? NSNumber)?.doubleValue, let ay = (a[1] as? NSNumber)?.doubleValue {
      stroke.anchor = CGPoint(x: ax, y: ay)
    }
    stroke.startMs = startMs
    stroke.role = item["role"] as? String
    stroke.group = item["group"] as? String
    stroke.visibility = visibility
    // The stroke's own layer fields win; the overlay route passes the layer's as fallback.
    stroke.layerId = (item["layerId"] as? String) ?? layerId
    stroke.z = (item["z"] as? NSNumber)?.intValue ?? z ?? 0
    stroke.kind = (item["kind"] as? String) ?? kind
    return stroke
  }

  /// A rasterized layer (text) provided by Dart as a PNG on disk; `x/y/w/h` are fractions of the
  /// OUTPUT frame (top-left origin). Same visibility semantics as strokes (nil = always visible).
  /// Mirrors Android's `ClipEditExporter.BitmapLayer`.
  struct BitmapLayer {
    let path: String
    let x: Double
    let y: Double
    let w: Double
    let h: Double
    var z: Int = 0
    var layerId: String? = nil
    var kind: String? = nil
    var visibility: Visibility? = nil
  }

  /// Tolerant parser (mirrors `TelestratorPayload.parseBitmap`): nil when the path or rect is
  /// missing/invalid; unknown fields are ignored. The file itself is checked at load time.
  static func parseBitmap(_ item: [String: Any]) -> BitmapLayer? {
    guard let path = item["path"] as? String,
      !path.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
    func num(_ key: String) -> Double? {
      guard let v = (item[key] as? NSNumber)?.doubleValue, v.isFinite else { return nil }
      return v
    }
    guard let x = num("x"), let y = num("y"), let w = num("w"), let h = num("h"), w > 0, h > 0
    else { return nil }
    return BitmapLayer(
      path: path, x: x, y: y, w: w, h: h,
      z: (item["z"] as? NSNumber)?.intValue ?? 0,
      layerId: item["layerId"] as? String,
      kind: item["kind"] as? String,
      visibility: parseVisibility(item["visibility"] as? [String: Any]))
  }

  static func parseBitmaps(_ raw: Any?) -> [BitmapLayer] {
    (raw as? [Any] ?? []).compactMap { ($0 as? [String: Any]).flatMap(parseBitmap) }
  }

  /// Decodes the PNG once and places it (scaled to its normalized rect) over an overlay of
  /// `width`x`height`. Core Image's origin is bottom-left, hence the inverted y. nil when the file
  /// is missing or unreadable: that layer is simply omitted.
  private static func loadBitmapImage(_ layer: BitmapLayer, width: Int, height: Int) -> CIImage? {
    guard FileManager.default.fileExists(atPath: layer.path),
      let cg = UIImage(contentsOfFile: layer.path)?.cgImage, cg.width > 0, cg.height > 0
    else { return nil }
    let boxW = layer.w * Double(width)
    let boxH = layer.h * Double(height)
    let scaleX = CGFloat(boxW / Double(cg.width))
    let scaleY = CGFloat(boxH / Double(cg.height))
    let tx = CGFloat(layer.x * Double(width))
    let ty = CGFloat(Double(height) - (layer.y * Double(height) + boxH))
    return CIImage(cgImage: cg)
      .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
      .transformed(by: CGAffineTransform(translationX: tx, y: ty))
  }

  /// Turns the `drawings` of the overlay route (sidecar layers) into temporal strokes plus the
  /// freeze points that hold the video, on the source axis (the overlay route never trims).
  /// A `freeze` layer holds its frame (its own hold, else `pauseMs`) and is visible only then; a
  /// `window` layer never pauses and is visible for `startMs <= t < endMs`, also during a hold.
  static func drawingPayload(
    drawings: [[String: Any]], pauseMs: Int64, lengthMs: Int64
  ) -> (strokes: [Stroke], analysis: Analysis) {
    var strokes: [Stroke] = []
    var holds: [Int64: Int64] = [:]
    for item in drawings {
      let atRaw = (item["atMs"] as? NSNumber)?.int64Value ?? 0
      let timing = item["timing"] as? [String: Any]
      let timingStart = max(0, (timing?["startMs"] as? NSNumber)?.int64Value ?? atRaw)
      var layer: [Stroke] = []
      let layerId = item["id"] as? String
      let layerZ = (item["z"] as? NSNumber)?.intValue
      let layerKind = item["kind"] as? String
      let isWindow = (timing?["mode"] as? String) == "window"
      if isWindow {
        let rawEnd = (timing?["endMs"] as? NSNumber)?.int64Value ?? 0
        let end = rawEnd > timingStart ? rawEnd : timingStart + 2500
        let visibility = Visibility(kind: "window", startMs: timingStart, endMs: end)
        for case let raw as [String: Any] in item["strokes"] as? [Any] ?? [] {
          if let stroke = parseStroke(
            raw, startMs: timingStart, visibility: visibility, layerId: layerId, z: layerZ, kind: layerKind) {
            layer.append(stroke)
          }
        }
      } else {
        let at = min(max(atRaw, 0), max(lengthMs, 0))
        let visibility = Visibility(kind: "freeze", atMs: at)
        for case let raw as [String: Any] in item["strokes"] as? [Any] ?? [] {
          // A freeze is a still: its track is ignored (spec section 2), the strokes stay where drawn.
          if var stroke = parseStroke(
            raw, startMs: at, visibility: visibility, layerId: layerId, z: layerZ, kind: layerKind) {
            stroke.track = nil
            layer.append(stroke)
          }
        }
        guard !layer.isEmpty else { continue }
        let requested = (item["holdMs"] as? NSNumber)?.int64Value
          ?? (timing?["freezeMs"] as? NSNumber)?.int64Value ?? pauseMs
        let hold = min(5000, max(1000, requested))
        holds[at] = max(holds[at] ?? 0, hold)
      }
      strokes.append(contentsOf: layer)
    }
    var analysis = Analysis()
    analysis.freezePoints = holds.keys.sorted().map { FreezePoint(atMs: $0, holdMs: holds[$0] ?? 0) }
    return (strokes, analysis)
  }

  // Times are relative to the trimmed clip, before speed changes.
  struct SpeedSegment { let startMs: Int64; let endMs: Int64; let rate: Double }
  struct FreezePoint { let atMs: Int64; let holdMs: Int64 }
  struct Analysis {
    var speedSegments: [SpeedSegment] = []
    var freezePoints: [FreezePoint] = []
    var isEmpty: Bool { speedSegments.isEmpty && freezePoints.isEmpty }
  }

  // MARK: Tactical zoom
  // Mirrors the Dart `zoomRectAt` / `ZoomRegion.fromJson` and Android's `ZoomPlan`; the three share
  // the vectors in app/test/vectors/zoom_vectors.json. Times are on the trimmed-clip axis (before
  // speed changes), so they use the same `sourceMs(at:in:)` clock as the drawings.

  /// Crop rectangle in video fractions, top-left origin; aspect locked (`w == h`).
  struct ZoomRect: Equatable { var x: Double; var y: Double; var w: Double; var h: Double }
  struct ZoomRegion {
    let startMs: Int64
    let endMs: Int64
    let rect: ZoomRect
    var easeInMs: Int64 = 300
    var easeOutMs: Int64 = 300
  }
  static let zoomFull = ZoomRect(x: 0, y: 0, w: 1, h: 1)
  static let zoomMinSize = 0.2

  /// Aspect-locked (larger side wins), at least `zoomMinSize`, inside the frame.
  static func lockZoomRect(x: Double, y: Double, w: Double, h: Double) -> ZoomRect {
    let s = min(1, max(zoomMinSize, (w.isFinite && h.isFinite) ? max(w, h) : 1))
    let nx = min(max(x.isFinite ? x : 0, 0), 1 - s)
    let ny = min(max(y.isFinite ? y : 0, 0), 1 - s)
    return ZoomRect(x: nx, y: ny, w: s, h: s)
  }

  /// Tolerant parser of the optional `zooms` payload: damaged entries are skipped, absent or
  /// wrong-typed input gives `[]`; the result is sorted and trimmed so regions never overlap.
  static func parseZooms(_ raw: Any?) -> [ZoomRegion] {
    guard let list = raw as? [Any] else { return [] }
    var regions: [ZoomRegion] = []
    for case let m as [String: Any] in list {
      func num(_ key: String) -> Double? {
        guard let v = (m[key] as? NSNumber)?.doubleValue, v.isFinite else { return nil }
        return v
      }
      guard let start = num("startMs"), let end = num("endMs"), end > start,
        let x = num("x"), let y = num("y"), let w = num("w"), let h = num("h") else { continue }
      func ease(_ key: String) -> Int64 { min(5000, max(0, Int64(num(key) ?? 300))) }
      regions.append(ZoomRegion(
        startMs: Int64(start), endMs: Int64(end), rect: lockZoomRect(x: x, y: y, w: w, h: h),
        easeInMs: ease("easeInMs"), easeOutMs: ease("easeOutMs")))
    }
    regions.sort { ($0.startMs, $0.endMs) < ($1.startMs, $1.endMs) }
    var out: [ZoomRegion] = []
    var cursor: Int64 = 0
    for r in regions {
      let start = max(r.startMs, cursor)
      if r.endMs <= start { continue }
      out.append(ZoomRegion(startMs: start, endMs: r.endMs, rect: r.rect, easeInMs: r.easeInMs, easeOutMs: r.easeOutMs))
      cursor = r.endMs
    }
    return out
  }

  /// Rectangle shown at `ms` of the trimmed clip: the full frame outside every region, smoothstep
  /// ease in / hold / ease out inside (eases shrink proportionally when they do not fit).
  static func zoomRect(at ms: Double, in regions: [ZoomRegion]) -> ZoomRect {
    for r in regions where ms >= Double(r.startMs) && ms < Double(r.endMs) {
      let duration = Double(r.endMs - r.startMs)
      var ein = Double(max(0, r.easeInMs)), eout = Double(max(0, r.easeOutMs))
      if ein + eout > duration {
        let k = duration / (ein + eout)
        ein *= k
        eout *= k
      }
      var u = 1.0
      if ein > 0 && ms < Double(r.startMs) + ein {
        u = (ms - Double(r.startMs)) / ein
      } else if eout > 0 && ms >= Double(r.endMs) - eout {
        u = 1 - (ms - (Double(r.endMs) - eout)) / eout
      }
      u = min(1, max(0, u))
      let t = u * u * (3 - 2 * u)
      let f = zoomFull
      return ZoomRect(
        x: f.x + (r.rect.x - f.x) * t, y: f.y + (r.rect.y - f.y) * t,
        w: f.w + (r.rect.w - f.w) * t, h: f.h + (r.rect.h - f.h) * t)
    }
    return zoomFull
  }

  /// Core Image transform that maps the crop `rect` (top-left fractions) of a frame with `extent`
  /// onto the whole extent. Core Image's origin is bottom-left, hence the inverted y.
  static func zoomTransform(_ rect: ZoomRect, extent: CGRect) -> CGAffineTransform {
    let originX = extent.minX + CGFloat(rect.x) * extent.width
    let originY = extent.minY + CGFloat(1 - rect.y - rect.h) * extent.height
    return CGAffineTransform(translationX: -originX, y: -originY)
      .concatenating(CGAffineTransform(scaleX: CGFloat(1 / rect.w), y: CGFloat(1 / rect.h)))
      .concatenating(CGAffineTransform(translationX: extent.minX, y: extent.minY))
  }

  enum Piece {
    case play(startMs: Int64, endMs: Int64, rate: Double)
    case freeze(atMs: Int64, holdMs: Int64)
  }

  /// Output-timeline entry: source ms advance `rate` per output ms from `srcStartMs` (0 = held frame).
  private struct TimelineEntry {
    let outStart: Double
    let outDuration: Double
    let srcStartMs: Double
    let rate: Double
  }

  /// Splits the trimmed clip at every speed boundary and freeze point.
  static func plan(lengthMs: Int64, analysis: Analysis) -> [Piece] {
    let segments = analysis.speedSegments.compactMap { s -> SpeedSegment? in
      let a = min(max(s.startMs, 0), lengthMs), b = min(max(s.endMs, 0), lengthMs)
      return b > a && s.rate > 0 ? SpeedSegment(startMs: a, endMs: b, rate: s.rate) : nil
    }
    let freezes = analysis.freezePoints.compactMap { f -> FreezePoint? in
      f.holdMs > 0 ? FreezePoint(atMs: min(max(f.atMs, 0), lengthMs), holdMs: f.holdMs) : nil
    }
    var cuts = Set<Int64>([0, lengthMs])
    for s in segments { cuts.insert(s.startMs); cuts.insert(s.endMs) }
    for f in freezes { cuts.insert(f.atMs) }
    let bounds = cuts.sorted()
    var pieces: [Piece] = []
    func addFreezes(at ms: Int64) {
      for f in freezes where f.atMs == ms { pieces.append(.freeze(atMs: f.atMs, holdMs: f.holdMs)) }
    }
    addFreezes(at: 0)
    for i in 0..<max(0, bounds.count - 1) {
      let a = bounds[i], b = bounds[i + 1]
      let rate = segments.last(where: { $0.startMs <= a && b <= $0.endMs })?.rate ?? 1
      pieces.append(.play(startMs: a, endMs: b, rate: rate))
      addFreezes(at: b)
    }
    return pieces
  }

  /// Builds a composition of the trimmed range with speed changes and held frames applied.
  private static func buildAnalysisComposition(
    asset: AVAsset, videoTrack: AVAssetTrack, startMs: Int64, endMs: Int64, analysis: Analysis
  ) throws -> (AVMutableComposition, [TimelineEntry]) {
    let composition = AVMutableComposition()
    guard let outVideo = composition.addMutableTrack(
      withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw mediaError("No se pudo crear la pista de vídeo") }
    outVideo.preferredTransform = videoTrack.preferredTransform
    let srcAudio = asset.tracks(withMediaType: .audio).first
    let outAudio = srcAudio == nil ? nil : composition.addMutableTrack(
      withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    let fps = videoTrack.nominalFrameRate > 0 ? Double(videoTrack.nominalFrameRate) : 30
    let frameMs = max(1, Int64((1000.0 / fps).rounded()))
    let lengthMs = endMs - startMs
    let base = CMTime(milliseconds: startMs)
    var cursor = CMTime.zero
    var timeline: [TimelineEntry] = []
    for piece in plan(lengthMs: lengthMs, analysis: analysis) {
      switch piece {
      case let .play(a, b, rate):
        let range = CMTimeRange(start: CMTimeAdd(base, CMTime(milliseconds: a)), duration: CMTime(milliseconds: b - a))
        guard CMTimeCompare(range.duration, .zero) > 0 else { continue }
        try outVideo.insertTimeRange(range, of: videoTrack, at: cursor)
        if let srcAudio, let outAudio {
          // Never ask for audio beyond what the track holds; report a real failure instead of
          // silently dropping the sound.
          let audioRange = range.intersection(srcAudio.timeRange)
          if CMTimeCompare(audioRange.duration, .zero) > 0 {
            do {
              try outAudio.insertTimeRange(audioRange, of: srcAudio, at: CMTimeAdd(cursor, CMTimeSubtract(audioRange.start, range.start)))
            } catch {
              throw mediaError("No se pudo añadir el audio del recorte: \(error.localizedDescription)")
            }
          }
        }
        let outSeconds = Double(b - a) / 1000.0 / rate
        let outDuration = CMTime(seconds: outSeconds, preferredTimescale: 600)
        if abs(rate - 1) > 0.0001 {
          composition.scaleTimeRange(CMTimeRange(start: cursor, duration: range.duration), toDuration: outDuration)
        }
        timeline.append(TimelineEntry(outStart: cursor.seconds, outDuration: outSeconds, srcStartMs: Double(a), rate: rate))
        cursor = CMTimeAdd(cursor, outDuration)
      case let .freeze(at, hold):
        // Stretch a single frame (the last one of the clip when freezing at its very end).
        let frameStart = max(0, min(at, lengthMs - frameMs))
        let range = CMTimeRange(
          start: CMTimeAdd(base, CMTime(milliseconds: frameStart)), duration: CMTime(milliseconds: frameMs))
        let heldFrame = CMTimeRange(start: cursor, duration: range.duration)
        try outVideo.insertTimeRange(range, of: videoTrack, at: cursor)
        outAudio?.insertEmptyTimeRange(heldFrame)
        let holdDuration = CMTime(milliseconds: hold)
        composition.scaleTimeRange(heldFrame, toDuration: holdDuration)
        timeline.append(TimelineEntry(outStart: cursor.seconds, outDuration: holdDuration.seconds, srcStartMs: Double(at), rate: 0))
        cursor = CMTimeAdd(cursor, holdDuration)
      }
    }
    guard !timeline.isEmpty else { throw mediaError("El recorte no contiene vídeo") }
    return (composition, timeline)
  }

  private static func sourceMs(at seconds: Double, in timeline: [TimelineEntry]) -> Double {
    guard let entry = timeline.last(where: { $0.outStart <= seconds + 1e-6 }) ?? timeline.first else { return 0 }
    return entry.srcStartMs + max(0, seconds - entry.outStart) * 1000.0 * entry.rate
  }

  /// True while the entry under `seconds` is a held (frozen) frame.
  private static func isHeld(at seconds: Double, in timeline: [TimelineEntry]) -> Bool {
    guard let entry = timeline.last(where: { $0.outStart <= seconds + 1e-6 }) ?? timeline.first else { return false }
    return entry.rate == 0
  }

  /// Composites a moving element's layer translated to where its track puts it at `ms`.
  private static func placeMoving(
    _ element: MovingElement, _ layer: CIImage, ms: Int64, extent: CGRect, width: Int, height: Int, over frame: CIImage
  ) -> CIImage {
    let pos = element.track.at(ms - element.startMs)
    let dx = CGFloat((pos.x - Double(element.anchor.x)) * Double(width))
    let dy = CGFloat((pos.y - Double(element.anchor.y)) * Double(height))
    // Core Image's origin is bottom-left, so a downward move is a negative y translation.
    return layer.transformed(by: CGAffineTransform(translationX: extent.minX + dx, y: extent.minY - dy))
      .composited(over: frame)
  }

  static func thumbnail(videoPath: String, outputPath: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .utility).async {
      do {
        let asset = AVURLAsset(url: URL(fileURLWithPath: videoPath))
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 640, height: 640)
        let seconds = min(max(asset.duration.seconds * 0.1, 0), 1.0)
        let cgImage = try generator.copyCGImage(
          at: CMTime(seconds: seconds, preferredTimescale: 600), actualTime: nil)
        guard let data = UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.82) else {
          throw mediaError("No se pudo codificar la miniatura")
        }
        try makeParentDirectory(for: outputPath)
        try data.write(to: URL(fileURLWithPath: outputPath), options: .atomic)
        DispatchQueue.main.async { result(outputPath) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "thumbnail_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  /// Burns the same optional intros, labels/title and five-second notes slide used by Android.
  static func overlay(
    input: String,
    output: String,
    title: String,
    tags: [Label],
    introVideos: [String],
    introSlides: [[String: Any]] = [],
    notes: String,
    notesAfterClip: Bool,
    showTitle: Bool,
    showTags: Bool,
    drawings: [[String: Any]] = [],
    drawingPauseSeconds: Int = 3,
    includeWatermark: Bool = true,
    notesTemplate: String = "tactical_board",
    notesBackgroundColor: Int = Int(0xff071426),
    notesAccentColor: Int = Int(0xff25c3e8),
    notesTextColor: Int = Int(0xffeaf2fa),
    notesBackgroundImagePath: String? = nil,
    notesLogoPath: String? = nil,
    bitmaps: [BitmapLayer] = [],
    result: @escaping FlutterResult
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      let work = URL(fileURLWithPath: output).deletingLastPathComponent()
        .appendingPathComponent(".vincere-export-\(UUID().uuidString)", isDirectory: true)
      do {
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let source = URL(fileURLWithPath: input)
        guard FileManager.default.fileExists(atPath: source.path) else {
          throw mediaError("El vídeo original no existe")
        }
        var sequence: [String] = []
        for (index, intro) in introVideos.enumerated() {
          let url = URL(fileURLWithPath: intro)
          guard FileManager.default.fileExists(atPath: url.path),
            (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) > 0
          else { throw mediaError("No se encuentra un vídeo de introducción: \(intro)") }
          if includeWatermark {
            let markedURL = work.appendingPathComponent("intro-marked-\(index).mp4")
            try renderOverlayVideo(inputPath: url.path, outputURL: markedURL, title: "", tags: [], strokes: [], startMs: nil, endMs: nil, includeWatermark: true)
            sequence.append(markedURL.path)
          } else {
            sequence.append(url.path)
          }
        }
        for (index, slide) in introSlides.enumerated() {
          guard let path = slide["path"] as? String,
            FileManager.default.fileExists(atPath: path),
            ((try? URL(fileURLWithPath: path).resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) > 0
          else { throw mediaError("No se encuentra el contenido de intro") }
          let isVideo = slide["isVideo"] as? Bool ?? false
          if isVideo {
            let customLogoPath = slide["logoPath"] as? String
            let introTitle = slide["title"] as? String ?? ""
            if includeWatermark || !introTitle.isEmpty || customLogoPath != nil {
              let markedURL = work.appendingPathComponent("intro-slide-marked-\(index).mp4")
              try renderOverlayVideo(
                inputPath: path, outputURL: markedURL, title: introTitle, tags: [], strokes: [],
                startMs: nil, endMs: nil, includeWatermark: includeWatermark,
                customLogoPath: customLogoPath)
              sequence.append(markedURL.path)
            } else {
              sequence.append(path)
            }
          } else {
            let imageIntroURL = work.appendingPathComponent("intro-image-\(index).mp4")
            try createNotesVideo(
              sourcePath: input,
              title: slide["title"] as? String ?? "Presentación",
              notes: " ",
              outputURL: imageIntroURL,
              template: slide["template"] as? String ?? "tactical_board",
              backgroundColor: (slide["backgroundColor"] as? NSNumber)?.intValue ?? Int(0xff071426),
              accentColor: (slide["accentColor"] as? NSNumber)?.intValue ?? Int(0xff25c3e8),
              textColor: (slide["textColor"] as? NSNumber)?.intValue ?? Int(0xffeaf2fa),
              backgroundImagePath: path,
              logoPath: slide["logoPath"] as? String,
              includeWatermark: includeWatermark)
            sequence.append(imageIntroURL.path)
          }
        }

        let hasNotes = !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        var notesPath: String?
        if hasNotes {
          let noteURL = work.appendingPathComponent("notes.mp4")
          try createNotesVideo(
            sourcePath: input, title: title, notes: notes, outputURL: noteURL,
            template: notesTemplate, backgroundColor: notesBackgroundColor,
            accentColor: notesAccentColor, textColor: notesTextColor,
            backgroundImagePath: notesBackgroundImagePath, logoPath: notesLogoPath,
            includeWatermark: includeWatermark)
          notesPath = noteURL.path
        }
        if let notesPath, !notesAfterClip { sequence.append(notesPath) }

        // Telestrator layers (spec section 4): freeze layers hold their frame, window layers follow
        // their time range. The whole clip is rendered (no trim), so the R axis is the source axis.
        var drawingStrokes: [Stroke] = []
        var drawingAnalysis: Analysis?
        var clipLengthMs: Int64?
        var drawingBitmaps: [BitmapLayer] = []
        if !drawings.isEmpty || !bitmaps.isEmpty {
          let asset = AVURLAsset(url: source)
          let seconds = CMTimeGetSeconds(asset.duration)
          guard seconds.isFinite, seconds > 0 else {
            throw mediaError("No se pudo determinar la duración del vídeo para insertar los dibujos")
          }
          let length = Int64(seconds * 1000)
          let pauseMs = Int64(min(5, max(1, drawingPauseSeconds))) * 1000
          let payload = drawingPayload(drawings: drawings, pauseMs: pauseMs, lengthMs: length)
          // A `freeze` bitmap holds its frame like a freeze drawing (clamped to the clip); a hold that
          // already exists at that instant is reused.
          var analysis = payload.analysis
          var layers: [BitmapLayer] = []
          for var layer in bitmaps {
            if let v = layer.visibility, v.kind == "freeze" {
              let at = min(max(v.atMs, 0), length)
              layer.visibility = Visibility(kind: "freeze", atMs: at)
              if !analysis.freezePoints.contains(where: { $0.atMs == at }) {
                analysis.freezePoints.append(FreezePoint(atMs: at, holdMs: pauseMs))
              }
            }
            layers.append(layer)
          }
          analysis.freezePoints.sort { $0.atMs < $1.atMs }
          if !payload.strokes.isEmpty || !layers.isEmpty {
            drawingStrokes = payload.strokes
            drawingAnalysis = analysis
            drawingBitmaps = layers
            clipLengthMs = length
          }
        }

        var clipPath = input
        if includeWatermark || (showTitle && !title.isEmpty) || (showTags && !tags.isEmpty) || clipLengthMs != nil {
          let renderedURL = work.appendingPathComponent("clip-overlay.mp4")
          try renderOverlayVideo(
            inputPath: input,
            outputURL: renderedURL,
            title: showTitle ? title : "",
            tags: showTags ? tags : [],
            strokes: drawingStrokes,
            startMs: clipLengthMs == nil ? nil : 0,
            endMs: clipLengthMs,
            includeWatermark: includeWatermark,
            analysis: drawingAnalysis,
            bitmaps: drawingBitmaps)
          clipPath = renderedURL.path
        }
        sequence.append(clipPath)
        if let notesPath, notesAfterClip { sequence.append(notesPath) }

        try concatSync(inputs: sequence, outputPath: output)
        try verifyOutput(output)
        try? FileManager.default.removeItem(at: work)
        DispatchQueue.main.async { result(output) }
      } catch {
        try? FileManager.default.removeItem(at: work)
        try? FileManager.default.removeItem(atPath: output)
        DispatchQueue.main.async {
          result(FlutterError(code: "overlay_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  /// Trims the source without changing it and burns the same labels plus drawing strokes.
  static func trimAnnotate(
    input: String,
    output: String,
    startMs: Int64,
    endMs: Int64,
    title: String,
    tags: [Label],
    strokes: [Stroke],
    includeWatermark: Bool = true,
    analysis: Analysis? = nil,
    bitmaps: [BitmapLayer] = [],
    zooms: [ZoomRegion] = [],
    result: @escaping FlutterResult
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        guard startMs >= 0, endMs > startMs else { throw mediaError("El intervalo de recorte no es válido") }
        try renderOverlayVideo(
          inputPath: input,
          outputURL: URL(fileURLWithPath: output),
          title: title,
          tags: tags,
          strokes: strokes,
          startMs: startMs,
          endMs: endMs,
          includeWatermark: includeWatermark,
          analysis: analysis,
          bitmaps: bitmaps,
          zooms: zooms)
        try verifyOutput(output)
        DispatchQueue.main.async { result(output) }
      } catch {
        try? FileManager.default.removeItem(atPath: output)
        DispatchQueue.main.async {
          result(FlutterError(code: "trim_annotate_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  /// Joins heterogeneous MP4s using a video composition. This re-encodes once to a common frame
  /// size, avoiding the incompatible-track failure of a sample-copy muxer when intros differ.
  static func concat(inputs: [String], output: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try concatSync(inputs: inputs, outputPath: output)
        try verifyOutput(output)
        DispatchQueue.main.async { result(nil) }
      } catch {
        try? FileManager.default.removeItem(atPath: output)
        DispatchQueue.main.async {
          result(FlutterError(code: "concat_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private static func renderOverlayVideo(
    inputPath: String,
    outputURL: URL,
    title: String,
    tags: [Label],
    strokes: [Stroke],
    startMs: Int64?,
    endMs: Int64?,
    includeWatermark: Bool = true,
    customLogoPath: String? = nil,
    analysis: Analysis? = nil,
    bitmaps: [BitmapLayer] = [],
    zooms: [ZoomRegion] = []
  ) throws {
    if includeWatermark && brandMark() == nil {
      throw mediaError("No se pudo cargar el logo oficial de VincereHandball")
    }
    let sourceURL = URL(fileURLWithPath: inputPath)
    guard FileManager.default.fileExists(atPath: sourceURL.path) else {
      throw mediaError("El vídeo original no existe")
    }
    try makeParentDirectory(for: outputURL.path)
    try? FileManager.default.removeItem(at: outputURL)
    let asset = AVURLAsset(url: sourceURL)
    guard let videoTrack = asset.tracks(withMediaType: .video).first else {
      throw mediaError("El archivo no contiene una pista de vídeo")
    }
    let natural = videoTrack.naturalSize.applying(videoTrack.preferredTransform)
    let width = max(2, Int(abs(natural.width).rounded(.up)))
    let height = max(2, Int(abs(natural.height).rounded(.up)))
    // Moving elements (dynamic telestrator) are drawn once into their own layer and translated per
    // frame; everything else stays in the single static overlay, so without tracks nothing changes.
    // Strokes with a `visibility` (temporal layers) are evaluated per frame; the rest keep the
    // original path, so a payload without visibility renders exactly as before.
    // Strokes are painted bottom to top by layer z (stable), like the editor preview. Fixed strokes
    // (no visibility) stay under the temporal layers, which are stacked by their lowest z.
    let strokes = orderByZ(strokes)
    let split = splitMotion(strokes.filter { $0.visibility == nil })
    var temporalKeys: [Visibility] = []
    for stroke in strokes {
      if let v = stroke.visibility, !temporalKeys.contains(v) { temporalKeys.append(v) }
    }
    let overlaySize = CGSize(width: CGFloat(width), height: CGFloat(height))
    // Every overlay bitmap (static, moving and temporal layers) is rasterised at most ~1920 px on the
    // long side and scaled back up in Core Image, so many layers do not each hold a full-resolution bitmap.
    let layerCap = 1920.0
    let layerScale = min(1.0, layerCap / Double(max(width, height)))
    let layerSize = CGSize(width: max(2, (Double(width) * layerScale).rounded()), height: max(2, (Double(height) * layerScale).rounded()))
    func scaledCI(_ image: UIImage) -> CIImage? {
      guard let ci = CIImage(image: image) else { return nil }
      return layerScale < 1
        ? ci.transformed(by: CGAffineTransform(scaleX: overlaySize.width / layerSize.width, y: overlaySize.height / layerSize.height))
        : ci
    }
    let overlayImage = makeOverlayImage(
      size: layerSize, title: title, tags: tags,
      strokes: split.fixed, includeWatermark: includeWatermark, customLogoPath: customLogoPath)
    let overlayCI = scaledCI(overlayImage)
    let movingLayers: [(element: MovingElement, image: CIImage)] = split.moving.compactMap { element in
      let layer = makeOverlayImage(
        size: layerSize, title: "", tags: [], strokes: element.strokes, includeWatermark: false)
      return scaledCI(layer).map { (element, $0) }
    }
    func temporalLayer(_ layerStrokes: [Stroke]) -> CIImage? {
      scaledCI(makeOverlayImage(size: layerSize, title: "", tags: [], strokes: layerStrokes, includeWatermark: false))
    }
    let temporalLayers: [(visibility: Visibility, still: CIImage?, moving: [(element: MovingElement, image: CIImage)])] =
      temporalKeys.map { key in
        let parts = splitMotion(strokes.filter { $0.visibility == key })
        let still: CIImage? = parts.fixed.isEmpty ? nil : temporalLayer(parts.fixed)
        let moving: [(element: MovingElement, image: CIImage)] = parts.moving.compactMap { element in
          temporalLayer(element.strokes).map { (element, $0) }
        }
        return (key, still, moving)
      }
    // Rasterized text layers: decoded once, positioned in the output frame, painted by z between the
    // stroke stages below. Missing/unreadable PNGs are skipped. The CIImages (and their CGImages)
    // live only as long as this export's handler, so nothing is retained after it finishes.
    let bitmapLayers: [(z: Int, visibility: Visibility?, image: CIImage)] = bitmaps.enumerated()
      .sorted { ($0.element.z, $0.offset) < ($1.element.z, $1.offset) }
      .compactMap { entry -> (z: Int, visibility: Visibility?, image: CIImage)? in
        loadBitmapImage(entry.element, width: width, height: height).map { (z: entry.element.z, visibility: entry.element.visibility, image: $0) }
      }
    let movingZ: [Int] = movingLayers.map { $0.element.strokes.map { $0.z }.min() ?? 0 }
    let temporalZ: [Int] = temporalKeys.map { key in strokes.filter { $0.visibility == key }.map { $0.z }.min() ?? 0 }

    // Speed segments and freezes need a composition; the trim is then baked into it.
    var workAsset: AVAsset = asset
    var timeline: [TimelineEntry] = []
    let activeAnalysis = analysis.flatMap { $0.isEmpty ? nil : $0 }
    let hasTimeEffects = !(activeAnalysis?.speedSegments.isEmpty ?? true) || !(activeAnalysis?.freezePoints.isEmpty ?? true)
    if let activeAnalysis, hasTimeEffects, let startMs, let endMs {
      guard asset.duration.isNumeric else { throw mediaError("No se pudo determinar la duración del vídeo") }
      let cap = min(CMTimeGetSeconds(asset.duration) * 1000, Double(endMs))
      let clampedEnd = max(startMs + 1, Int64(cap))
      let built = try buildAnalysisComposition(
        asset: asset, videoTrack: videoTrack, startMs: startMs, endMs: clampedEnd, analysis: activeAnalysis)
      workAsset = built.0
      timeline = built.1
    } else if let startMs, let endMs {
      // No composition: compositionTime is the asset time, so the trim start offsets it.
      timeline = [TimelineEntry(outStart: Double(startMs) / 1000, outDuration: Double(endMs - startMs) / 1000, srcStartMs: 0, rate: 1)]
    }
    let frameTimeline = timeline
    let videoComposition = AVMutableVideoComposition(
      asset: workAsset,
      applyingCIFiltersWithHandler: { request in
        let extent = request.sourceImage.extent
        var frame = request.sourceImage
        if let overlayCI {
          frame = overlayCI.transformed(by: CGAffineTransform(translationX: extent.minX, y: extent.minY))
            .composited(over: frame)
        }
        if !movingLayers.isEmpty || !temporalLayers.isEmpty || !bitmapLayers.isEmpty {
          // Source time on the trimmed clip's timeline; a held frame advances at rate 0, so moving
          // elements stay put while the picture is frozen.
          let seconds = request.compositionTime.seconds
          let ms = Int64(sourceMs(at: seconds, in: frameTimeline))
          let heldNow = isHeld(at: seconds, in: frameTimeline)
          // Bitmap layers go on top of every stage whose z is not above theirs (bottom to top).
          var bitmapIndex = 0
          func paintBitmaps(below z: Int?, _ target: inout CIImage) {
            while bitmapIndex < bitmapLayers.count, z == nil || bitmapLayers[bitmapIndex].z < z! {
              let item = bitmapLayers[bitmapIndex]
              bitmapIndex += 1
              guard isVisible(item.visibility, sourceMs: ms, held: heldNow) else { continue }
              target = item.image.transformed(by: CGAffineTransform(translationX: extent.minX, y: extent.minY))
                .composited(over: target)
            }
          }
          for (index, (element, layer)) in movingLayers.enumerated() {
            paintBitmaps(below: movingZ[index], &frame)
            frame = placeMoving(element, layer, ms: ms, extent: extent, width: width, height: height, over: frame)
          }
          if !temporalLayers.isEmpty {
            let held = heldNow
            for (index, layer) in temporalLayers.enumerated() where isVisible(layer.visibility, sourceMs: ms, held: held) {
              paintBitmaps(below: temporalZ[index], &frame)
              if let still = layer.still {
                frame = still.transformed(by: CGAffineTransform(translationX: extent.minX, y: extent.minY))
                  .composited(over: frame)
              }
              for (element, image) in layer.moving {
                frame = placeMoving(element, image, ms: ms, extent: extent, width: width, height: height, over: frame)
              }
            }
          }
          paintBitmaps(below: nil, &frame)
        }
        if !zooms.isEmpty {
          // The frame already holds the video plus every drawing and text, so they zoom with it.
          // Same clock as the layers above (trimmed axis, rate 0 while a frame is held).
          let zoomMs = sourceMs(at: request.compositionTime.seconds, in: frameTimeline)
          let rect = zoomRect(at: zoomMs, in: zooms)
          if rect != zoomFull {
            frame = frame.transformed(by: zoomTransform(rect, extent: extent)).cropped(to: extent)
          }
        }
        request.finish(with: frame, context: nil)
      })
    let measuredFPS = videoTrack.nominalFrameRate > 0 ? Int(videoTrack.nominalFrameRate.rounded()) : 30
    let sourceFPS = Int32(min(120, max(1, measuredFPS)))
    videoComposition.frameDuration = CMTime(value: 1, timescale: sourceFPS)

    guard let exporter = AVAssetExportSession(asset: workAsset, presetName: AVAssetExportPresetHighestQuality) else {
      throw mediaError("No se pudo preparar el exportador de vídeo")
    }
    exporter.outputURL = outputURL
    exporter.outputFileType = .mp4
    exporter.shouldOptimizeForNetworkUse = true
    exporter.videoComposition = videoComposition
    // Keep the pitch of speed-changed audio natural.
    exporter.audioTimePitchAlgorithm = .spectral
    let duration = asset.duration
    // A speed/freeze composition already contains exactly the trimmed range.
    if workAsset === asset, let startMs, let endMs {
      let start = CMTime(milliseconds: startMs)
      let requestedEnd = CMTime(milliseconds: endMs)
      let end = CMTimeCompare(requestedEnd, duration) < 0 ? requestedEnd : duration
      guard CMTimeCompare(end, start) > 0 else { throw mediaError("El recorte queda fuera de la duración del vídeo") }
      exporter.timeRange = CMTimeRange(start: start, end: end)
    }
    try runExport(exporter)
    try verifyOutput(outputURL.path)
  }

  private static func concatSync(inputs: [String], outputPath: String) throws {
    guard !inputs.isEmpty else { throw mediaError("No hay vídeos para unir") }
    if inputs.count == 1 {
      let source = URL(fileURLWithPath: inputs[0])
      let target = URL(fileURLWithPath: outputPath)
      guard FileManager.default.fileExists(atPath: source.path) else {
        throw mediaError("No se encuentra el vídeo que se va a exportar")
      }
      try makeParentDirectory(for: outputPath)
      if source.standardizedFileURL == target.standardizedFileURL { return }
      try? FileManager.default.removeItem(at: target)
      try FileManager.default.copyItem(at: source, to: target)
      return
    }
    let composition = AVMutableComposition()
    guard let outputVideo = composition.addMutableTrack(
      withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
      throw mediaError("No se pudo crear la pista de vídeo")
    }
    let outputAudio = composition.addMutableTrack(
      withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)

    var cursor = CMTime.zero
    var renderSize: CGSize?
    var renderArea: CGFloat = 0
    for path in inputs {
      let url = URL(fileURLWithPath: path)
      guard FileManager.default.fileExists(atPath: url.path) else {
        throw mediaError("No se encuentra uno de los vídeos que se van a unir: \(path)")
      }
      let asset = AVURLAsset(url: url)
      guard let sourceVideo = asset.tracks(withMediaType: .video).first else {
        throw mediaError("Uno de los archivos no contiene vídeo: \(url.lastPathComponent)")
      }
      let duration = sourceVideo.timeRange.duration
      guard CMTimeCompare(duration, .zero) > 0 else {
        throw mediaError("Uno de los vídeos tiene duración cero: \(url.lastPathComponent)")
      }
      let range = CMTimeRange(start: sourceVideo.timeRange.start, duration: duration)
      do {
        try outputVideo.insertTimeRange(range, of: sourceVideo, at: cursor)
      } catch {
        throw mediaError("No se pudo añadir \(url.lastPathComponent): \(error.localizedDescription)")
      }
      if let sourceAudio = asset.tracks(withMediaType: .audio).first,
        let outputAudio {
        let audioTrackDuration = sourceAudio.timeRange.duration
        let audioDuration = CMTimeCompare(audioTrackDuration, duration) < 0 ? audioTrackDuration : duration
        if CMTimeCompare(audioDuration, .zero) > 0 {
          try outputAudio.insertTimeRange(
            CMTimeRange(start: sourceAudio.timeRange.start, duration: audioDuration),
            of: sourceAudio,
            at: cursor)
        }
      }

      let bounds = CGRect(origin: .zero, size: sourceVideo.naturalSize)
        .applying(sourceVideo.preferredTransform).standardized
      let orientedSize = CGSize(width: max(2, abs(bounds.width)), height: max(2, abs(bounds.height)))
      // Intros and generated slides may appear before the match clip in the sequence. Choose
      // the largest source dimensions, not automatically the first item, so a low-resolution
      // intro cannot force the main recording to be exported at a smaller resolution/aspect.
      let cap = 1920.0 / max(orientedSize.width, orientedSize.height)
      let scale = min(1.0, cap)
      let candidateSize = CGSize(
        width: max(2, (orientedSize.width * scale).rounded(.down)),
        height: max(2, (orientedSize.height * scale).rounded(.down)))
      let candidateArea = candidateSize.width * candidateSize.height
      if candidateArea > renderArea {
        renderSize = candidateSize
        renderArea = candidateArea
      }
      cursor = CMTimeAdd(cursor, duration)
    }

    guard CMTimeCompare(cursor, .zero) > 0, let size = renderSize else {
      throw mediaError("No se ha podido determinar la duración o resolución del vídeo final")
    }

    let videoComposition = AVMutableVideoComposition()
    videoComposition.renderSize = size
    let outputFPS = inputs.reduce(Int32(30)) { current, path in
      let asset = AVURLAsset(url: URL(fileURLWithPath: path))
      let measuredFPS = asset.tracks(withMediaType: .video).first.map {
        $0.nominalFrameRate > 0 ? Int($0.nominalFrameRate.rounded()) : 30
      } ?? 30
      let rate = Int32(min(120, max(1, measuredFPS)))
      return max(current, rate)
    }
    videoComposition.frameDuration = CMTime(value: 1, timescale: outputFPS)
    var instructions: [AVMutableVideoCompositionInstruction] = []
    var elapsed = CMTime.zero
    for path in inputs {
      let asset = AVURLAsset(url: URL(fileURLWithPath: path))
      guard let source = asset.tracks(withMediaType: .video).first else { continue }
      let duration = source.timeRange.duration
      let segmentRange = CMTimeRange(start: elapsed, duration: duration)
      let instruction = AVMutableVideoCompositionInstruction()
      instruction.timeRange = segmentRange
      instruction.backgroundColor = UIColor.black.cgColor
      let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: outputVideo)
      let transform = fitTransform(track: source, renderSize: size)
      layer.setTransform(transform, at: elapsed)
      instruction.layerInstructions = [layer]
      instructions.append(instruction)
      elapsed = CMTimeAdd(elapsed, duration)
    }
    videoComposition.instructions = instructions

    let outputURL = URL(fileURLWithPath: outputPath)
    try makeParentDirectory(for: outputPath)
    try? FileManager.default.removeItem(at: outputURL)
    guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
      throw mediaError("No se pudo preparar la unión de vídeos")
    }
    exporter.outputURL = outputURL
    exporter.outputFileType = .mp4
    exporter.shouldOptimizeForNetworkUse = true
    exporter.videoComposition = videoComposition
    try runExport(exporter)
  }

  private static func fitTransform(track: AVAssetTrack, renderSize: CGSize) -> CGAffineTransform {
    let preferred = track.preferredTransform
    let rawBounds = CGRect(origin: .zero, size: track.naturalSize).applying(preferred).standardized
    let sourceSize = CGSize(width: max(1, abs(rawBounds.width)), height: max(1, abs(rawBounds.height)))
    let scale = min(renderSize.width / sourceSize.width, renderSize.height / sourceSize.height)
    let dx = (renderSize.width - sourceSize.width * scale) / 2
    let dy = (renderSize.height - sourceSize.height * scale) / 2
    return preferred
      .concatenating(CGAffineTransform(translationX: -rawBounds.minX, y: -rawBounds.minY))
      .concatenating(CGAffineTransform(scaleX: scale, y: scale))
      .concatenating(CGAffineTransform(translationX: dx, y: dy))
  }

  private static func createNotesVideo(
    sourcePath: String,
    title: String,
    notes: String,
    outputURL: URL,
    template: String,
    backgroundColor: Int,
    accentColor: Int,
    textColor: Int,
    backgroundImagePath: String?,
    logoPath: String?,
    includeWatermark: Bool = true
  ) throws {
    if includeWatermark && brandMark() == nil {
      throw mediaError("No se pudo cargar el logo oficial de VincereHandball")
    }
    let source = AVURLAsset(url: URL(fileURLWithPath: sourcePath))
    guard let track = source.tracks(withMediaType: .video).first else {
      throw mediaError("No se puede crear la diapositiva: el clip no tiene vídeo")
    }
    let transformed = track.naturalSize.applying(track.preferredTransform)
    let maxDimension = max(abs(transformed.width), abs(transformed.height))
    let factor = min(1.0, 1280.0 / max(1.0, maxDimension))
    let width = evenDimension(abs(transformed.width) * factor)
    let height = evenDimension(abs(transformed.height) * factor)
    let orientedSize = CGSize(width: CGFloat(width), height: CGFloat(height))
    let image = makeNotesImage(
      size: orientedSize, title: title, notes: notes, template: template,
      backgroundColor: backgroundColor, accentColor: accentColor, textColor: textColor,
      backgroundImagePath: backgroundImagePath, logoPath: logoPath,
      includeWatermark: includeWatermark)
    try writeStillVideo(image: image, outputURL: outputURL, size: orientedSize)
  }

  private static func writeStillVideo(image: UIImage, outputURL: URL, size: CGSize) throws {
    try makeParentDirectory(for: outputURL.path)
    try? FileManager.default.removeItem(at: outputURL)
    let width = evenDimension(size.width)
    let height = evenDimension(size.height)
    let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
    let settings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: width,
      AVVideoHeightKey: height,
      AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 3_000_000],
    ]
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
    input.expectsMediaDataInRealTime = false
    let attributes: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferWidthKey as String: width,
      kCVPixelBufferHeightKey as String: height,
      kCVPixelBufferCGImageCompatibilityKey as String: true,
      kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
    ]
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input, sourcePixelBufferAttributes: attributes)
    guard writer.canAdd(input) else { throw mediaError("No se pudo crear la pista de la diapositiva") }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? mediaError("No se pudo iniciar la diapositiva") }
    writer.startSession(atSourceTime: .zero)
    guard let pool = adaptor.pixelBufferPool else { throw mediaError("No hay memoria para generar la diapositiva") }

    do {
      for frame in 0..<150 {
        let deadline = Date().addingTimeInterval(10)
        while !input.isReadyForMoreMediaData {
          if Date() > deadline { throw mediaError("Tiempo agotado al generar la diapositiva de notas") }
          Thread.sleep(forTimeInterval: 0.005)
        }
        var optionalBuffer: CVPixelBuffer?
        let status = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &optionalBuffer)
        guard status == kCVReturnSuccess, let buffer = optionalBuffer else {
          throw mediaError("No se pudo reservar memoria para la diapositiva")
        }
        try draw(image: image, into: buffer, width: width, height: height)
        let presentationTime = CMTime(value: Int64(frame), timescale: 30)
        guard adaptor.append(buffer, withPresentationTime: presentationTime) else {
          throw writer.error ?? mediaError("No se pudo escribir un fotograma de la diapositiva")
        }
      }
      input.markAsFinished()
      try finishWriter(writer)
    } catch {
      writer.cancelWriting()
      throw error
    }
  }

  private static func finishWriter(_ writer: AVAssetWriter) throws {
    let semaphore = DispatchSemaphore(value: 0)
    writer.finishWriting { semaphore.signal() }
    guard semaphore.wait(timeout: .now() + 60) == .success,
      writer.status == .completed else {
      throw writer.error ?? mediaError("No se pudo finalizar la diapositiva de notas")
    }
  }

  private static func draw(image: UIImage, into buffer: CVPixelBuffer, width: Int, height: Int) throws {
    let lockStatus = CVPixelBufferLockBaseAddress(buffer, [])
    guard lockStatus == kCVReturnSuccess else {
      throw mediaError("No se pudo bloquear el fotograma de la diapositiva")
    }
    defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
    guard let base = CVPixelBufferGetBaseAddress(buffer),
      let context = CGContext(
        data: base,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue),
      let cgImage = image.cgImage
    else { throw mediaError("No se pudo dibujar la diapositiva de notas") }
    context.clear(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: 1, y: -1)
    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
  }

  private static func makeOverlayImage(
    size: CGSize,
    title: String,
    tags: [Label],
    strokes: [Stroke],
    includeWatermark: Bool,
    customLogoPath: String? = nil
  ) -> UIImage {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = false
    return UIGraphicsImageRenderer(size: size, format: format).image { context in
      let cg = context.cgContext
      cg.clear(CGRect(origin: .zero, size: size))
      let scale = max(0.55, min(2.0, size.width / 1280.0))
      let margin = 28.0 * scale
      let top = 24.0 * scale
      let height = 50.0 * scale
      let horizontal = 18.0 * scale
      let radius = 12.0 * scale
      let fontSize = 25.0 * scale
      let font = UIFont.boldSystemFont(ofSize: fontSize)
      let textColor = UIColor.white
      var left = margin
      for tag in tags {
        let maxWidth = max(0, size.width * 0.58 - left - horizontal * 2)
        if maxWidth <= 0 { break }
        let text = fitted(tag.name, font: font, maxWidth: maxWidth)
        if text.isEmpty { continue }
        let textSize = (text as NSString).size(withAttributes: [.font: font])
        let boxWidth = textSize.width + horizontal * 2
        let rect = CGRect(x: left, y: top, width: boxWidth, height: height)
        let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
        color(fromARGB: tag.color).setFill()
        path.fill()
        let tagForeground = contrastingTextColor(for: color(fromARGB: tag.color))
        (text as NSString).draw(
          at: CGPoint(x: left + horizontal, y: top + (height - textSize.height) / 2),
          withAttributes: [.font: font, .foregroundColor: tagForeground])
        left += boxWidth + 10.0 * scale
      }
      let mark = includeWatermark ? brandMark() : nil
      let logoSize = mark == nil ? 0 : min(height * 1.08, size.width * 0.075)
      let logoLeft = size.width - margin - logoSize
      if !title.isEmpty {
        let right = logoSize > 0 ? logoLeft - 10 * scale : size.width - margin
        let maxWidth = max(0, min(size.width * 0.38 - margin - horizontal * 2, right - margin))
        let text = fitted(title, font: font, maxWidth: maxWidth)
        if !text.isEmpty {
          let textSize = (text as NSString).size(withAttributes: [.font: font])
          let boxWidth = textSize.width + horizontal * 2
          let rect = CGRect(x: right - boxWidth, y: top, width: boxWidth, height: height)
          UIBezierPath(roundedRect: rect, cornerRadius: radius).applyFill(UIColor(red: 6/255, green: 20/255, blue: 38/255, alpha: 0.9))
          (text as NSString).draw(
            at: CGPoint(x: rect.minX + horizontal, y: top + (height - textSize.height) / 2),
            withAttributes: [.font: font, .foregroundColor: textColor])
        }
      }
      if let mark, logoSize > 0 {
        let logoTop = top - (logoSize - height) / 2
        mark.draw(in: CGRect(x: logoLeft, y: logoTop, width: logoSize, height: logoSize))
      }
      if let path = customLogoPath, let customLogo = UIImage(contentsOfFile: path) {
        let maxWidth = min(size.width * 0.12, height * 2.2)
        let aspect = customLogo.size.width / max(1, customLogo.size.height)
        var logoWidth = maxWidth
        var logoHeight = logoWidth / aspect
        let maxHeight = size.height * 0.16
        if logoHeight > maxHeight {
          logoHeight = maxHeight
          logoWidth = logoHeight * aspect
        }
        let rect = CGRect(x: margin, y: size.height - margin - logoHeight, width: logoWidth, height: logoHeight)
        UIBezierPath(roundedRect: rect.insetBy(dx: -10 * scale, dy: -10 * scale), cornerRadius: 10 * scale)
          .applyFill(UIColor(red: 7/255, green: 20/255, blue: 38/255, alpha: 0.6))
        customLogo.draw(in: rect)
      }
      let baseStrokeWidth = max(3, min(12, min(size.width, size.height) * 0.012))
      for stroke in strokes where !stroke.points.isEmpty {
        // Editor width 5 maps to the legacy thickness; legacy payloads (nil) keep it as is.
        let strokeWidth = stroke.width.map { max(2, min(36, baseStrokeWidth * $0 / 5)) } ?? baseStrokeWidth
        color(fromARGB: stroke.color).withAlphaComponent(
          color(fromARGB: stroke.color).cgColor.alpha * max(0, min(1, stroke.opacity))).setStroke()
        let path = UIBezierPath()
        path.lineWidth = strokeWidth
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        let points = stroke.points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
        path.move(to: points[0])
        for point in points.dropFirst() { path.addLine(to: point) }
        if points.count == 1 {
          path.addArc(withCenter: points[0], radius: strokeWidth / 2, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        }
        path.stroke()
      }
    }
  }

  private static func makeNotesImage(
    size: CGSize,
    title: String,
    notes: String,
    template: String,
    backgroundColor: Int,
    accentColor: Int,
    textColor: Int,
    backgroundImagePath: String?,
    logoPath: String?,
    includeWatermark: Bool
  ) -> UIImage {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    return UIGraphicsImageRenderer(size: size, format: format).image { context in
      let bounds = CGRect(origin: .zero, size: size)
      let bg = color(fromARGB: backgroundColor)
      let accent = color(fromARGB: accentColor)
      let foreground = color(fromARGB: textColor)
      if let path = backgroundImagePath, let image = UIImage(contentsOfFile: path) {
        let factor = max(size.width / image.size.width, size.height / image.size.height)
        let drawSize = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        image.draw(in: CGRect(x: (size.width - drawSize.width) / 2,
                              y: (size.height - drawSize.height) / 2,
                              width: drawSize.width, height: drawSize.height))
        UIColor.black.withAlphaComponent(0.58).setFill()
        context.cgContext.fill(bounds)
      } else if template == "sports_card" {
        let colors = [bg.cgColor, accent.cgColor, bg.cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) {
          context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
        }
      } else {
        bg.setFill()
        context.cgContext.fill(bounds)
      }

      let scale = size.width / 1280.0
      if template == "tactical_board" {
        let court = bounds.insetBy(dx: size.width * 0.12, dy: size.height * 0.12)
        let path = UIBezierPath(roundedRect: court, cornerRadius: 8 * scale)
        path.lineWidth = 2 * scale
        UIColor.white.withAlphaComponent(0.22).setStroke()
        path.stroke()
        let center = UIBezierPath()
        center.move(to: CGPoint(x: size.width / 2, y: court.minY))
        center.addLine(to: CGPoint(x: size.width / 2, y: court.maxY))
        center.addArc(withCenter: CGPoint(x: size.width / 2, y: size.height / 2), radius: size.height * 0.18, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        center.lineWidth = 2 * scale
        UIColor.white.withAlphaComponent(0.22).setStroke()
        center.stroke()
      }

      let compactTemplate = template == "minimal_dark" || template == "scoreboard_tv"
      let margin = (compactTemplate ? 42.0 : 68.0) * scale
      let card = bounds.insetBy(dx: margin, dy: margin)
      if !compactTemplate {
        UIBezierPath(roundedRect: card, cornerRadius: 28.0 * scale)
          .applyFill(UIColor(red: 7/255, green: 20/255, blue: 38/255, alpha: 0.88))
        let accentBar = CGRect(x: card.minX, y: card.minY, width: 8 * scale, height: card.height)
        UIBezierPath(roundedRect: accentBar, cornerRadius: 4 * scale).applyFill(accent)
      }
      let header = "VINCERE HANDBALL  /  NOTAS DEL ENTRENAMIENTO"
      if template == "scoreboard_tv" {
        // Broadcast-style strip: accent block with its label + the header on a dark bar.
        let bar = CGRect(x: card.minX, y: card.minY, width: card.width, height: 76 * scale)
        UIBezierPath(roundedRect: bar, cornerRadius: 14 * scale)
          .applyFill(UIColor(red: 7/255, green: 20/255, blue: 38/255, alpha: 0.94))
        let block = CGRect(x: bar.minX, y: bar.minY, width: 230 * scale, height: bar.height)
        UIBezierPath(roundedRect: block, cornerRadius: 14 * scale).applyFill(accent)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        accent.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let luma = 0.299 * red + 0.587 * green + 0.114 * blue
        let blockAttributes: [NSAttributedString.Key: Any] = [
          .font: UIFont.boldSystemFont(ofSize: 24 * scale),
          .foregroundColor: luma > 0.6 ? UIColor.black : UIColor.white,
        ]
        let blockLabel = "ANÁLISIS" as NSString
        let blockTextSize = blockLabel.size(withAttributes: blockAttributes)
        blockLabel.draw(
          at: CGPoint(x: block.midX - blockTextSize.width / 2, y: block.midY - blockTextSize.height / 2),
          withAttributes: blockAttributes)
        let headerAttributes: [NSAttributedString.Key: Any] = [
          .font: UIFont.boldSystemFont(ofSize: 22 * scale),
          .foregroundColor: accent,
        ]
        let headerTextSize = (header as NSString).size(withAttributes: headerAttributes)
        (header as NSString).draw(
          at: CGPoint(x: block.maxX + 24 * scale, y: bar.midY - headerTextSize.height / 2),
          withAttributes: headerAttributes)
      } else {
        (header as NSString).draw(
          at: CGPoint(x: card.minX + 48 * scale, y: card.minY + 42 * scale),
          withAttributes: [.font: UIFont.boldSystemFont(ofSize: 22 * scale), .foregroundColor: accent])
      }
      let titleText = title.isEmpty ? "Análisis del clip" : title
      let titleRect = CGRect(x: card.minX + 56 * scale, y: card.minY + 92 * scale,
                             width: card.width - 112 * scale, height: 120 * scale)
      (titleText as NSString).draw(
        in: titleRect,
        withAttributes: [.font: UIFont.boldSystemFont(ofSize: 44 * scale),
                         .foregroundColor: foreground, .paragraphStyle: centeredParagraph()])
      let dividerY = titleRect.maxY + 24 * scale
      let divider = UIBezierPath(roundedRect: CGRect(x: card.minX + 88 * scale, y: dividerY,
                                                      width: card.width - 176 * scale, height: 2 * scale), cornerRadius: 1 * scale)
      divider.applyFill(accent.withAlphaComponent(0.75))
      let notesRect = CGRect(x: card.minX + 75 * scale, y: dividerY + 24 * scale,
                             width: card.width - 150 * scale,
                             height: max(40, card.maxY - dividerY - 100 * scale))
      (notes as NSString).draw(
        in: notesRect,
        withAttributes: [.font: UIFont.systemFont(ofSize: 30 * scale),
                         .foregroundColor: foreground, .paragraphStyle: centeredParagraph()])
      if let path = logoPath, let logo = UIImage(contentsOfFile: path) {
        let logoSize = 76 * scale
        logo.draw(in: CGRect(x: card.minX + 24 * scale,
                             y: card.minY + 18 * scale, width: logoSize, height: logoSize))
      }
      if includeWatermark, let mark = brandMark() {
        let markSize = 58 * scale
        mark.draw(in: CGRect(x: size.width - 28 * scale - markSize,
                             y: 24 * scale, width: markSize, height: markSize))
      }
    }
  }

  private static func brandMark() -> UIImage? {
    let assetRelativePath = "flutter_assets/assets/branding/vincere_mark.png"
    var candidates: [URL] = [
      Bundle.main.bundleURL.appendingPathComponent(assetRelativePath),
      Bundle.main.bundleURL.appendingPathComponent("Frameworks/App.framework/" + assetRelativePath),
      Bundle.main.bundleURL.appendingPathComponent("App.framework/" + assetRelativePath),
    ]
    if let frameworks = Bundle.main.privateFrameworksURL {
      candidates.append(frameworks.appendingPathComponent("App.framework/" + assetRelativePath))
    }
    if let bundledPath = Bundle.main.path(
      forResource: "flutter_assets/assets/branding/vincere_mark",
      ofType: "png") {
      candidates.insert(URL(fileURLWithPath: bundledPath), at: 0)
    }
    for candidate in candidates where FileManager.default.fileExists(atPath: candidate.path) {
      if let image = UIImage(contentsOfFile: candidate.path) { return image }
    }
    return nil
  }

  private static func centeredParagraph() -> NSMutableParagraphStyle {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.lineBreakMode = .byWordWrapping
    return style
  }

  private static func fitted(_ text: String, font: UIFont, maxWidth: CGFloat) -> String {
    if maxWidth <= 0 { return "" }
    if (text as NSString).size(withAttributes: [.font: font]).width <= maxWidth { return text }
    var candidate = text
    while !candidate.isEmpty {
      candidate.removeLast()
      let test = candidate.trimmingCharacters(in: .whitespacesAndNewlines) + "…"
      if (test as NSString).size(withAttributes: [.font: font]).width <= maxWidth { return test }
    }
    return ""
  }

  private static func contrastingTextColor(for color: UIColor) -> UIColor {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    func linear(_ component: CGFloat) -> CGFloat {
      component <= 0.04045 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
    }
    let luminance = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    return luminance > 0.48 ? UIColor(red: 16/255, green: 32/255, blue: 51/255, alpha: 1) : .white
  }

  private static func color(fromARGB value: Int) -> UIColor {
    let unsigned = UInt32(bitPattern: Int32(truncatingIfNeeded: value))
    return UIColor(
      red: CGFloat((unsigned >> 16) & 0xff) / 255,
      green: CGFloat((unsigned >> 8) & 0xff) / 255,
      blue: CGFloat(unsigned & 0xff) / 255,
      alpha: CGFloat((unsigned >> 24) & 0xff) / 255)
  }

  private static func runExport(_ exporter: AVAssetExportSession) throws {
    let semaphore = DispatchSemaphore(value: 0)
    exporter.exportAsynchronously { semaphore.signal() }
    guard semaphore.wait(timeout: .now() + 15 * 60) == .success else {
      exporter.cancelExport()
      throw mediaError("Tiempo agotado durante la exportación de vídeo")
    }
    guard exporter.status == .completed else {
      throw exporter.error ?? mediaError("La exportación no ha terminado correctamente")
    }
  }

  private static func verifyOutput(_ path: String) throws {
    let file = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: path),
      (try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) > 0
    else { throw mediaError("No se ha generado un archivo MP4 válido") }
    let asset = AVURLAsset(url: file)
    guard asset.tracks(withMediaType: .video).first != nil,
      CMTimeCompare(asset.duration, .zero) > 0
    else { throw mediaError("El archivo exportado no contiene un vídeo reproducible") }
  }

  private static func makeParentDirectory(for path: String) throws {
    let parent = URL(fileURLWithPath: path).deletingLastPathComponent()
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
  }

  private static func evenDimension(_ value: CGFloat) -> Int {
    let rounded = max(2, Int(value.rounded(.down)))
    return rounded.isMultiple(of: 2) ? rounded : rounded - 1
  }

  private static func mediaError(_ message: String) -> NSError {
    NSError(domain: "VincereHandball.ClipMedia", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
  }
}

private extension UIBezierPath {
  func applyFill(_ color: UIColor) {
    color.setFill()
    fill()
  }
}

private extension CMTime {
  init(milliseconds: Int64) {
    self.init(value: milliseconds, timescale: 1000)
  }
}
