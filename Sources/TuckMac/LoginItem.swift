import ServiceManagement

/// Whether Tuck opens when the user logs in.
public enum LoginItem {
    public static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    public static func set(_ on: Bool) throws {
        guard on else { return try SMAppService.mainApp.unregister() }
        try SMAppService.mainApp.register()
        if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
}
