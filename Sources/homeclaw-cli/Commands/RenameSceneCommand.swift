import ArgumentParser
import Foundation

/// Renames a visible HomeKit scene while preserving its UUID and automation references.
struct RenameScene: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "rename-scene",
        abstract: "Rename a HomeKit scene in place"
    )

    @Argument(help: "Scene name or UUID")
    var scene: String

    @Argument(help: "New name for the scene")
    var newName: String

    @Option(name: .long, help: "Home name or UUID (defaults to primary home)")
    var home: String?

    @Flag(name: .long, help: "Preview changes without applying")
    var dryRun = false

    @Flag(name: .long, help: "Output raw JSON")
    var json = false

    func run() throws {
        if let error = validateInput(scene, label: "scene") { throw ValidationError(error) }
        if let error = validateInput(newName, label: "new name") { throw ValidationError(error) }

        var args: [String: Any] = [
            "id": scene,
            "new_name": newName,
            "dry_run": dryRun,
        ]
        if let home { args["home"] = home }

        let response = try SocketClient.sendAny(command: "rename_scene", args: args)

        guard response.success else {
            throw ValidationError(response.error ?? "Unknown error")
        }

        if shouldOutputJSON(json) {
            printJSON(response.data?.value)
            return
        }

        guard let result = response.data?.value as? [String: Any] else {
            print("Done.")
            return
        }

        let oldName = result["old_name"] as? String ?? scene
        let renamedTo = result["new_name"] as? String ?? newName
        let isDryRun = result["dry_run"] as? Bool ?? false

        if isDryRun {
            print("DRY RUN — would rename scene '\(oldName)' → '\(renamedTo)'")
        } else {
            print("Renamed scene '\(oldName)' → '\(renamedTo)'")
        }
    }
}
