import Foundation
enum BroadcastShare {
	static let appGroup = "group.com.amniscient.haven"
	static let frameName = "broadcast_frame.jpg"
	static let stateKey = "broadcast_state"
	static let widthKey = "broadcast_w"
	static let heightKey = "broadcast_h"
	static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }
	static func write(state: String) {
		defaults?.set(state, forKey: stateKey)
	}
	static func write(size w: Int, _ h: Int) {
		guard let d = defaults else { return }
		d.set(w, forKey: widthKey)
		d.set(h, forKey: heightKey)
	}
	static func readState() -> String { defaults?.string(forKey: stateKey) ?? "stopped" }
	static func readSize() -> (Int, Int) {
		guard let d = defaults else { return (720, 1280) }
		let w = d.integer(forKey: widthKey)
		let h = d.integer(forKey: heightKey)
		return (w > 0 ? w : 720, h > 0 ? h : 1280)
	}
	static func frameURL() -> URL? {
		FileManager.default
			.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
			.appendingPathComponent(frameName)
	}
	static func clear() {
		write(state: "stopped")
		if let u = frameURL() { try? FileManager.default.removeItem(at: u) }
	}
}
