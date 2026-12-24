import CryptoKit
import Foundation
import Security
enum PushKey {
	case ready([String: String])
	case locked
	case unavailable
}
enum PushCrypto {
	static let accessGroup = "SMYWHJKC74.com.amniscient.haven.push"
	private static let lock = NSLock()
	private static let item: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "com.amniscient.haven.pushkey", kSecAttrAccount as String: "device", kSecAttrAccessGroup as String: accessGroup]
	static func b64u(_ d: Data) -> String { d.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
	static func unb64u(_ s: String) -> Data? {
		var t = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
		while t.count % 4 != 0 { t += "=" }
		return Data(base64Encoded: t)
	}
	private static func stored() -> (status: OSStatus, data: Data?) {
		var out: CFTypeRef?
		let status = SecItemCopyMatching(item.merging([kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]) { a, _ in a } as CFDictionary, &out)
		return (status, out as? Data)
	}
	private static func parts(_ d: Data?) -> (key: P256.KeyAgreement.PrivateKey, auth: Data)? {
		guard let d, d.count == 48, let k = try? P256.KeyAgreement.PrivateKey(rawRepresentation: Data(d.prefix(32))) else { return nil }
		return (k, Data(d.suffix(16)))
	}
	private static func published(_ k: P256.KeyAgreement.PrivateKey, _ auth: Data) -> [String: String] { ["p256dh": b64u(k.publicKey.x963Representation), "auth": b64u(auth)] }
	static func deviceKey() -> PushKey {
		lock.lock()
		defer { lock.unlock() }
		let found = stored()
		if let p = parts(found.data) { return .ready(published(p.key, p.auth)) }
		if found.status != errSecItemNotFound && found.status != errSecSuccess { return found.status == errSecInteractionNotAllowed ? .locked : .unavailable }
		var auth = Data(count: 16)
		guard auth.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }) == errSecSuccess else { return .unavailable }
		let k = P256.KeyAgreement.PrivateKey()
		SecItemDelete(item as CFDictionary)
		let added = SecItemAdd(item.merging([kSecValueData as String: k.rawRepresentation + auth, kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]) { a, _ in a } as CFDictionary, nil)
		return added == errSecSuccess ? .ready(published(k, auth)) : added == errSecInteractionNotAllowed ? .locked : .unavailable
	}
	private static func hmac(_ key: Data, _ data: Data) -> Data { Data(HMAC<SHA256>.authenticationCode(for: data, using: SymmetricKey(data: key))) }
	static func open(key: P256.KeyAgreement.PrivateKey, auth: Data, payload: Data) -> Data? {
		let p = [UInt8](payload)
		guard p.count >= 103, p[20] == 65 else { return nil }
		let sender = Data(p[21..<86])
		guard let pub = try? P256.KeyAgreement.PublicKey(x963Representation: sender), let secret = try? key.sharedSecretFromKeyAgreement(with: pub) else { return nil }
		let ikm = hmac(hmac(auth, secret.withUnsafeBytes { Data($0) }), Data("WebPush: info\0".utf8) + key.publicKey.x963Representation + sender + Data([1]))
		let prk = hmac(Data(p[0..<16]), ikm)
		let cek = hmac(prk, Data("Content-Encoding: aes128gcm\0".utf8) + Data([1])).prefix(16)
		let nonce = hmac(prk, Data("Content-Encoding: nonce\0".utf8) + Data([1])).prefix(12)
		guard let n = try? AES.GCM.Nonce(data: nonce), let box = try? AES.GCM.SealedBox(nonce: n, ciphertext: Data(p[86..<(p.count - 16)]), tag: Data(p[(p.count - 16)...])), var plain = try? AES.GCM.open(box, using: SymmetricKey(data: cek)) else { return nil }
		while plain.last == 0 { plain.removeLast() }
		if plain.last == 2 || plain.last == 1 { plain.removeLast() }
		return plain
	}
	static func fields(_ plain: Data) -> [String: String]? { ((try? JSONSerialization.jsonObject(with: plain)) as? [String: Any])?.compactMapValues { $0 as? String } }
	static func read(_ enc: String) -> [String: String]? {
		guard let payload = unb64u(enc), let p = parts(stored().data), let plain = open(key: p.key, auth: p.auth, payload: payload) else { return nil }
		return fields(plain)
	}
}
