import UIKit
import UniformTypeIdentifiers
final class ShareViewController: UIViewController {
	override func viewDidLoad() {
		super.viewDidLoad()
		view.backgroundColor = .systemBackground
		harvest()
	}
	private func harvest() {
		let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
		let providers = items.flatMap { $0.attachments ?? [] }
		loadAll(providers, index: 0, text: "", files: []) { text, files in
			ShareInbox.write(text: text, fileData: files)
			self.openHost()
			self.extensionContext?.completeRequest(returningItems: nil)
		}
	}
	private func loadAll(
		_ providers: [NSItemProvider],
		index: Int,
		text: String,
		files: [(name: String, data: Data)],
		done: @escaping (String, [(name: String, data: Data)]) -> Void
	) {
		if index >= providers.count {
			done(text, files)
			return
		}
		let provider = providers[index]
		next(provider, text: text, files: files) { newText, newFiles in
			self.loadAll(providers, index: index + 1, text: newText, files: newFiles, done: done)
		}
	}
	private func next(
		_ provider: NSItemProvider,
		text: String,
		files: [(name: String, data: Data)],
		done: @escaping (String, [(name: String, data: Data)]) -> Void
	) {
		if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
			provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, _ in
				var nextText = text
				if nextText.isEmpty {
					if let s = item as? String { nextText = s }
					else if let data = item as? Data, let s = String(data: data, encoding: .utf8) { nextText = s }
				}
				DispatchQueue.main.async { done(nextText, files) }
			}
			return
		}
		if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
			provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { item, _ in
				var nextText = text
				if nextText.isEmpty {
					if let url = item as? URL, url.scheme == "http" || url.scheme == "https" {
						nextText = url.absoluteString
					} else if let s = item as? String { nextText = s }
				}
				DispatchQueue.main.async { done(nextText, files) }
			}
			return
		}
		let type = [UTType.image, UTType.movie, UTType.data].first { provider.hasItemConformingToTypeIdentifier($0.identifier) }
		guard let type else {
			done(text, files)
			return
		}
		provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { item, _ in
			var nextFiles = files
			if let data = Self.bytes(item) {
				nextFiles.append((Self.filename(provider, type: type), data))
			}
			DispatchQueue.main.async { done(text, nextFiles) }
		}
	}
	private static func bytes(_ item: NSSecureCoding?) -> Data? {
		if let data = item as? Data { return data }
		if let url = item as? URL { return try? Data(contentsOf: url) }
		if let img = item as? UIImage { return img.jpegData(compressionQuality: 0.9) }
		return nil
	}
	private static func filename(_ provider: NSItemProvider, type: UTType) -> String {
		if let suggested = provider.suggestedName, !suggested.isEmpty { return suggested }
		if type.conforms(to: .image) { return "shared.jpg" }
		if type.conforms(to: .movie) { return "shared.mp4" }
		return "shared.bin"
	}
	private func openHost() {
		guard let url = URL(string: "haven://share") else { return }
		var responder: UIResponder? = self
		while let current = responder {
			if let app = current as? UIApplication {
				app.open(url)
				return
			}
			responder = current.next
		}
		extensionContext?.open(url, completionHandler: nil)
	}
}
