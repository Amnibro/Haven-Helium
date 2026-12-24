import Foundation
enum ShareInbox {
	static let groupId = "group.com.amniscient.haven"
	static let textKey = "share_text"
	static let pathsKey = "share_paths"
	static let tsKey = "share_ts"
	static var defaults: UserDefaults? { UserDefaults(suiteName: groupId) }
	static var container: URL? {
		FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupId)
	}
	static func write(text: String, fileData: [(name: String, data: Data)]) {
		guard let defaults, let container else { return }
		let dir = container.appendingPathComponent("share_inbox", isDirectory: true)
		try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
		(try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil))?.forEach {
			try? FileManager.default.removeItem(at: $0)
		}
		var paths: [String] = []
		for (i, item) in fileData.enumerated() {
			let safe = item.name.replacingOccurrences(of: "/", with: "_")
			let dest = dir.appendingPathComponent("\(Int(Date().timeIntervalSince1970 * 1000))_\(i)_\(safe)")
			try? item.data.write(to: dest)
			if FileManager.default.fileExists(atPath: dest.path) { paths.append(dest.path) }
		}
		defaults.set(text, forKey: textKey)
		defaults.set(paths, forKey: pathsKey)
		defaults.set(Date().timeIntervalSince1970, forKey: tsKey)
	}
}
