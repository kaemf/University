import Foundation
import Security

// Resolves the real App Group at runtime from this process's own
// entitlements. Needed because SideStore (free Apple ID) rewrites the
// App Group identifier (appends the team id), so the build-time constant
// no longer matches what is actually provisioned. Falls back to the
// original id for normal (App Store / paid) signing where it is kept.
enum AppGroupResolver {
  static let fallback = "group.ua.edu.ztu.ztuschedule"

  static func current() -> String {
    guard let task = SecTaskCreateFromSelf(nil),
          let value = SecTaskCopyValueForEntitlement(
            task, "com.apple.security.application-groups" as CFString, nil),
          let groups = value as? [String],
          let first = groups.first
    else {
      return fallback
    }
    return first
  }
}
