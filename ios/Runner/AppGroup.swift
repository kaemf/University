import Foundation

// Resolves the real App Group at runtime. SideStore (free Apple ID)
// rewrites the App Group identifier (appends the team id) when it
// re-signs, so the build-time constant no longer matches what is
// actually provisioned. The signed bundle carries an
// `embedded.mobileprovision` whose Entitlements list the real group;
// parse it. Falls back to the original id for normal signing (App Store /
// paid) where the id is kept and no profile parsing is needed.
//
// Shared by the Runner app and the ScheduleWidget extension; each reads
// its OWN bundle's profile (Bundle.main differs per target).
enum AppGroupResolver {
  static let fallback = "group.ua.edu.ztu.ztuschedule"

  static func current() -> String {
    guard
      let url = Bundle.main.url(
        forResource: "embedded", withExtension: "mobileprovision"),
      let data = try? Data(contentsOf: url),
      let group = appGroup(fromProfile: data)
    else {
      return fallback
    }
    return group
  }

  // A .mobileprovision is a CMS blob with a plain-text XML plist inside.
  private static func appGroup(fromProfile data: Data) -> String? {
    guard let raw = String(data: data, encoding: .isoLatin1),
          let start = raw.range(of: "<?xml"),
          let end = raw.range(of: "</plist>")
    else { return nil }
    let plistText = String(raw[start.lowerBound..<end.upperBound])
    guard let plistData = plistText.data(using: .isoLatin1),
          let plist = try? PropertyListSerialization.propertyList(
            from: plistData, options: [], format: nil) as? [String: Any],
          let entitlements = plist["Entitlements"] as? [String: Any],
          let groups = entitlements["com.apple.security.application-groups"]
            as? [String],
          let first = groups.first
    else { return nil }
    return first
  }
}
