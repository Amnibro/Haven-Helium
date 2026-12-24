import WidgetKit
@objc(HVWidgets) final class HVWidgets: NSObject {
	@objc static func reload() { [WidgetCore.kind, WidgetCore.serversKind].forEach { WidgetCenter.shared.reloadTimelines(ofKind: $0) } }
}
