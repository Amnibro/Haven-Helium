import ReplayKit
import CoreImage
import UIKit
class SampleHandler: RPBroadcastSampleHandler {
	private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
	private var lastFrameAt: TimeInterval = 0
	private let fps: Double = 10
	private let targetWidth: CGFloat = 720
	private var container: URL? {
		FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: BroadcastShare.appGroup)
	}
	override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
		BroadcastShare.defaults?.removeObject(forKey: "broadcast_leave")
		BroadcastShare.write(state: "started")
	}
	override func broadcastPaused() { BroadcastShare.write(state: "paused") }
	override func broadcastResumed() { BroadcastShare.write(state: "started") }
	override func broadcastFinished() {
		BroadcastShare.write(state: "stopped")
	}
	override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
		guard sampleBufferType == .video else { return }
		if BroadcastShare.defaults?.bool(forKey: "broadcast_leave") == true {
			BroadcastShare.write(state: "stopped")
			finishBroadcastWithError(NSError(domain: "Haven", code: 1, userInfo: [NSLocalizedFailureReasonErrorKey: "Screen sharing stopped in Haven."]))
			return
		}
		let now = Date().timeIntervalSinceReferenceDate
		if now - lastFrameAt < 1.0 / fps { return }
		lastFrameAt = now
		guard let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
		guard let dir = container else { return }
		var image = CIImage(cvPixelBuffer: pixels)
		let ext = image.extent
		guard ext.width > 0, ext.height > 0 else { return }
		let scale = min(targetWidth / ext.width, 1)
		if scale < 1 { image = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale)) }
		let origin = image.extent.origin
		if origin.x != 0 || origin.y != 0 {
			image = image.transformed(by: CGAffineTransform(translationX: -origin.x, y: -origin.y))
		}
		let key = CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String)
		guard let data = ciContext.jpegRepresentation(
			of: image,
			colorSpace: CGColorSpaceCreateDeviceRGB(),
			options: [key: 0.5]
		) else { return }
		let dest = dir.appendingPathComponent(BroadcastShare.frameName)
		let tmp = dir.appendingPathComponent(BroadcastShare.frameName + ".tmp")
		try? data.write(to: tmp)
		try? FileManager.default.removeItem(at: dest)
		try? FileManager.default.moveItem(at: tmp, to: dest)
		BroadcastShare.write(size: Int(image.extent.width), Int(image.extent.height))
	}
}
