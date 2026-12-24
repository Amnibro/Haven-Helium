import UserNotifications
final class NotificationService: UNNotificationServiceExtension {
	static func apply(_ f: [String: String], to c: UNMutableNotificationContent) {
		c.title = f["title"] ?? c.title
		c.body = f["body"] ?? c.body
		c.threadIdentifier = f["tag"] ?? c.threadIdentifier
		var info = c.userInfo
		info["enc"] = nil
		f.filter { $0.key != "title" && $0.key != "body" }.forEach { info[$0.key] = $0.value }
		c.userInfo = info
	}
	override func didReceive(_ request: UNNotificationRequest, withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
		guard let c = request.content.mutableCopy() as? UNMutableNotificationContent, let enc = c.userInfo["enc"] as? String, let f = PushCrypto.read(enc) else { return contentHandler(request.content) }
		Self.apply(f, to: c)
		contentHandler(c)
	}
}
