import Flutter
import UIKit
import XCTest

@testable import Runner

/// Runs the telestrator vectors shared with Dart and Kotlin (app/test/vectors/telestrator_vectors.json).
/// Not executable on the Windows dev machine: run from Xcode (Product > Test) on a Mac.
class RunnerTests: XCTestCase {

  private func loadVectors() throws -> [String: Any] {
    // .../app/ios/RunnerTests/RunnerTests.swift -> .../app/test/vectors/telestrator_vectors.json
    let url = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("test/vectors/telestrator_vectors.json")
    let data = try Data(contentsOf: url)
    let json = try JSONSerialization.jsonObject(with: data)
    return try XCTUnwrap(json as? [String: Any])
  }

  func testIsVisibleMatchesSharedVectors() throws {
    let vectors = try loadVectors()
    for case let v as [String: Any] in vectors["visible"] as? [Any] ?? [] {
      let name = v["name"] as? String ?? "?"
      let timing = try XCTUnwrap(v["timing"] as? [String: Any], name)
      let start = try XCTUnwrap((timing["startMs"] as? NSNumber)?.int64Value, name)
      let visibility: ClipMedia.Visibility
      if timing["mode"] as? String == "window" {
        let end = try XCTUnwrap((timing["endMs"] as? NSNumber)?.int64Value, name)
        visibility = ClipMedia.Visibility(kind: "window", startMs: start, endMs: end)
      } else {
        visibility = ClipMedia.Visibility(kind: "freeze", atMs: start)
      }
      let hold = (v["holdFrameMs"] as? NSNumber)?.int64Value
      let position = try XCTUnwrap((v["positionMs"] as? NSNumber)?.int64Value, name)
      let expected = try XCTUnwrap(v["expected"] as? Bool, name)
      XCTAssertEqual(
        ClipMedia.isVisible(visibility, sourceMs: hold ?? position, held: hold != nil), expected, name)
    }
    XCTAssertTrue(ClipMedia.isVisible(nil, sourceMs: 12345, held: false))
  }

  func testPlanMatchesSharedVectors() throws {
    let vectors = try loadVectors()
    func describe(_ kind: String, _ a: Int64, _ b: Int64, _ rate: Double) -> String {
      kind == "play" ? "play \(a) \(b) \(rate)" : "freeze \(a) \(b)"
    }
    for case let v as [String: Any] in vectors["pieces"] as? [Any] ?? [] {
      let name = v["name"] as? String ?? "?"
      var analysis = ClipMedia.Analysis()
      for case let s as [String: Any] in v["speedSegments"] as? [Any] ?? [] {
        analysis.speedSegments.append(ClipMedia.SpeedSegment(
          startMs: (s["startMs"] as! NSNumber).int64Value, endMs: (s["endMs"] as! NSNumber).int64Value,
          rate: (s["rate"] as! NSNumber).doubleValue))
      }
      for case let f as [String: Any] in v["freezePoints"] as? [Any] ?? [] {
        analysis.freezePoints.append(ClipMedia.FreezePoint(
          atMs: (f["atMs"] as! NSNumber).int64Value, holdMs: (f["holdMs"] as! NSNumber).int64Value))
      }
      let length = (v["lengthMs"] as! NSNumber).int64Value
      let actual = ClipMedia.plan(lengthMs: length, analysis: analysis).map { piece -> String in
        switch piece {
        case let .play(a, b, rate): return describe("play", a, b, rate)
        case let .freeze(at, hold): return describe("freeze", at, hold, 0)
        }
      }
      var expected: [String] = []
      for case let e as [String: Any] in v["expected"] as? [Any] ?? [] {
        if e["kind"] as? String == "play" {
          expected.append(describe(
            "play", (e["startMs"] as! NSNumber).int64Value, (e["endMs"] as! NSNumber).int64Value,
            (e["rate"] as! NSNumber).doubleValue))
        } else {
          expected.append(describe("freeze", (e["atMs"] as! NSNumber).int64Value, (e["holdMs"] as! NSNumber).int64Value, 0))
        }
      }
      XCTAssertEqual(actual, expected, name)
    }
  }

  func testOverlayDrawingPayloadFreezeAndWindow() {
    let stroke: [String: Any] = ["color": 0xffff0000, "points": [[0.1, 0.2], [0.3, 0.4]]]
    let drawings: [[String: Any]] = [
      ["atMs": 1000, "strokes": [stroke], "timing": ["mode": "freeze", "startMs": 1000, "freezeMs": 2000]],
      ["atMs": 500, "strokes": [stroke], "timing": ["mode": "window", "startMs": 500, "endMs": 1500]],
      ["atMs": 1000, "strokes": [stroke]],  // legacy: no timing, uses the global pause
    ]
    let payload = ClipMedia.drawingPayload(drawings: drawings, pauseMs: 3000, lengthMs: 10_000)
    XCTAssertEqual(payload.strokes.count, 3)
    XCTAssertEqual(payload.strokes[1].visibility, ClipMedia.Visibility(kind: "window", startMs: 500, endMs: 1500))
    // Same frame: the freezes merge into one hold with the larger value; the window adds none.
    XCTAssertEqual(payload.analysis.freezePoints.count, 1)
    XCTAssertEqual(payload.analysis.freezePoints.first?.atMs, 1000)
    XCTAssertEqual(payload.analysis.freezePoints.first?.holdMs, 3000)
  }

  func testParseBitmapValidAndTolerant() {
    let valid: [String: Any] = [
      "path": "/data/cache/text_1.png", "x": 0.1, "y": 0.2, "w": 0.5, "h": 0.25, "z": 3,
      "layerId": "L1", "kind": "text",
      "visibility": ["kind": "window", "startMs": 1000, "endMs": 2500],
      "futureField": [1, 2],
    ]
    let b = ClipMedia.parseBitmap(valid)
    XCTAssertEqual(b?.path, "/data/cache/text_1.png")
    XCTAssertEqual(b?.z, 3)
    XCTAssertEqual(b?.visibility, ClipMedia.Visibility(kind: "window", startMs: 1000, endMs: 2500))
    // Without visibility: always visible; optional fields default.
    let bare = ClipMedia.parseBitmap(["path": "/a.png", "x": 0, "y": 0, "w": 1, "h": 1])
    XCTAssertNotNil(bare)
    XCTAssertNil(bare?.visibility)
    XCTAssertEqual(bare?.z, 0)
    XCTAssertTrue(ClipMedia.isVisible(bare?.visibility, sourceMs: 99_999, held: false))
    // Invalid items are dropped.
    var noPath = valid; noPath["path"] = nil
    XCTAssertNil(ClipMedia.parseBitmap(noPath))
    var zeroW = valid; zeroW["w"] = 0
    XCTAssertNil(ClipMedia.parseBitmap(zeroW))
    XCTAssertEqual(ClipMedia.parseBitmaps([valid, "bad", ["path": "/x.png"]]).count, 1)
    XCTAssertTrue(ClipMedia.parseBitmaps(nil).isEmpty)
  }

  // MARK: Tactical zoom (vectors shared with Dart and Kotlin: app/test/vectors/zoom_vectors.json)

  private func loadZoomVectors() throws -> [String: Any] {
    let url = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("test/vectors/zoom_vectors.json")
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
    return try XCTUnwrap(json as? [String: Any])
  }

  func testZoomRectMatchesSharedVectors() throws {
    let vectors = try loadZoomVectors()
    for case let v as [String: Any] in vectors["rectAt"] as? [Any] ?? [] {
      let name = v["name"] as? String ?? "?"
      let regions = ClipMedia.parseZooms(v["regions"])
      let ms = try XCTUnwrap((v["ms"] as? NSNumber)?.doubleValue, name)
      let want = try XCTUnwrap(v["expected"] as? [NSNumber], name).map { $0.doubleValue }
      let got = ClipMedia.zoomRect(at: ms, in: regions)
      XCTAssertEqual(got.x, want[0], accuracy: 1e-9, name)
      XCTAssertEqual(got.y, want[1], accuracy: 1e-9, name)
      XCTAssertEqual(got.w, want[2], accuracy: 1e-9, name)
      XCTAssertEqual(got.h, want[3], accuracy: 1e-9, name)
    }
  }

  func testParseZoomsMatchesSharedVectors() throws {
    let vectors = try loadZoomVectors()
    for case let v as [String: Any] in vectors["parse"] as? [Any] ?? [] {
      let name = v["name"] as? String ?? "?"
      let input: Any? = v["input"] is NSNull ? nil : v["input"]
      let parsed = ClipMedia.parseZooms(input)
      let expected = v["expected"] as? [[String: Any]] ?? []
      XCTAssertEqual(parsed.count, expected.count, name)
      for (i, e) in expected.enumerated() where i < parsed.count {
        XCTAssertEqual(parsed[i].startMs, (e["startMs"] as? NSNumber)?.int64Value, name)
        XCTAssertEqual(parsed[i].endMs, (e["endMs"] as? NSNumber)?.int64Value, name)
        XCTAssertEqual(parsed[i].easeInMs, (e["easeInMs"] as? NSNumber)?.int64Value, name)
        XCTAssertEqual(parsed[i].easeOutMs, (e["easeOutMs"] as? NSNumber)?.int64Value, name)
        let rect = (e["rect"] as? [NSNumber] ?? []).map { $0.doubleValue }
        XCTAssertEqual(parsed[i].rect.x, rect[0], accuracy: 1e-9, name)
        XCTAssertEqual(parsed[i].rect.y, rect[1], accuracy: 1e-9, name)
        XCTAssertEqual(parsed[i].rect.w, rect[2], accuracy: 1e-9, name)
        XCTAssertEqual(parsed[i].rect.h, rect[3], accuracy: 1e-9, name)
      }
    }
  }

  func testZoomTransformMapsCropToWholeFrame() {
    // Crop = top-right quarter (top-left origin). In Core Image (y up) it is x 50..100, y 50..100.
    let extent = CGRect(x: 0, y: 0, width: 100, height: 100)
    let t = ClipMedia.zoomTransform(ClipMedia.ZoomRect(x: 0.5, y: 0, w: 0.5, h: 0.5), extent: extent)
    let lo = CGPoint(x: 50, y: 50).applying(t)
    let hi = CGPoint(x: 100, y: 100).applying(t)
    XCTAssertEqual(lo.x, 0, accuracy: 1e-6)
    XCTAssertEqual(lo.y, 0, accuracy: 1e-6)
    XCTAssertEqual(hi.x, 100, accuracy: 1e-6)
    XCTAssertEqual(hi.y, 100, accuracy: 1e-6)
  }
}
