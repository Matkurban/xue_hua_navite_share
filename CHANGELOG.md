## 1.1.2

* **Windows & Linux**:
  * Fixed CMake build failure (`C1083` / missing headers when compiling subdirectory sources) by adding `PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}"` to `target_include_directories(${PLUGIN_NAME} ...)` in both `windows/CMakeLists.txt` and `linux/CMakeLists.txt`.

## 1.1.1

* **Android**:
  * Removed undeclared implicit `androidx.core.net.toUri` (`androidx.core:core-ktx`) dependency from `DirectIntentShareHandler` and `SharePayload`, switching to standard Android SDK `Uri.parse(...)` so standalone plugin compilation succeeds with zero AndroidX dependencies.
  * Fixed potential `IllegalStateException: Reply already submitted` in `SystemSheetShareHandler` by clearing `pendingShareResult`, `chosenComponentName`, and `ChooserTargetReceiver` callback before returning an error when `startActivityForResult` throws.
* **Linux**:
  * Fixed `AppChooserHandler` to use `g_object_steal_data` for idempotent single-reply handling and connected the GTK `destroy` signal so closing the parent window while the chooser is open still completes the pending `FlMethodCall` with a `dismissed` result instead of hanging.

## 1.1.0

* **Architecture**: Refactored all 5 native platform implementations (`android`, `ios`, `macos`, `windows`, `linux`) to follow strict one-type-per-file modular architecture with zero compiler warnings across all 6 platforms while keeping the public Dart API and `xue_hua_navite_share` MethodChannel protocol 100% backward compatible.
* **Android**:
  * **Security**: Replaced query-parameter path resolution in `XueHuaShareFileProvider` with an opaque UUID token registry (`SharedFileRegistry` / `SharedFileEntry`) to prevent arbitrary path traversal.
  * Fixed Android 14+ (API 34+) mutable implicit `PendingIntent` crash and Activity `BroadcastReceiver` leak by registering an explicit `ChooserTargetReceiver` (`android:exported="false"`) in `AndroidManifest.xml`, and properly resolving pending share results in `onDetachedFromEngine`.
  * Fixed URI read-permission grants to query `shareIntent` instead of `chooserIntent` (and added `FLAG_GRANT_READ_URI_PERMISSION` to `chooserIntent`), added `FLAG_ACTIVITY_NEW_TASK` for non-Activity `fileExplorer` launches, unified `SharePayload` parsing (`EXTRA_CC`/`EXTRA_BCC`, `items` aggregation, `coerceByteArray`), and added short UUIDs to temp filenames.
* **iOS**:
  * Enabled `PrivacyInfo.xcprivacy` resource bundling in SwiftPM `Package.swift`.
  * Fixed `mailto:` sharing to aggregate `items` text/URLs, include `cc`/`bcc` parameters, and execute `UIApplication.shared` / `UIPasteboard.general` calls on the main thread.
  * Added short UUIDs to temp filenames and made `canShare` validate real shareable items without writing temp files to disk.
* **macOS**:
  * Enabled `PrivacyInfo.xcprivacy` resource bundling in SwiftPM `Package.swift`.
  * Fixed `SharingServiceMapper` service matching and exclusion filtering, added zero-disk-side-effect probe mode for `canShare`, ensured AppKit UI calls run on the main thread with safe pending-session handling, added short UUIDs to temp filenames, and replaced deprecated `NSSharingService.sharingServices(forItems:)` usage on macOS 13+.
* **Windows**:
  * Fixed missing `<iomanip>` header in `EncodingUtils` and improved `ExplorerShareHandler::RevealFiles` to normalize paths, group by parent directory, multi-select files via `SHOpenFolderAndSelectItems`, and free all PIDLs.
  * Removed dead `LoadLibraryW` / stub system-sheet code (accurately reporting `supportsSystemShareSheet: false`), added `emailRecipients`/`cc`/`bcc` support to `MailShareHandler`, and added atomic counters to temp filenames.
* **Linux**:
  * Restricted `mailto:` launching strictly to `targetService == "mail"` (with `emailRecipients`/`cc`/`bcc`), while `systemSheet` text/URL shares fall back cleanly to the GTK clipboard or `unavailable`.
  * Made `GtkAppChooserDialog` asynchronous with `GTK_IS_WINDOW` validation and `FlMethodCall` reference management, canonicalized paths in `FileManagerHandler`, added atomic counters to temp filenames, and eliminated `FlMethodChannel` reference cycles via weak pointers in plugin disposal.
* **Web**:
  * Fixed Blob download race condition by deferring `URL.revokeObjectURL` instead of revoking synchronously after `anchor.click()`.
  * Fixed `mailto:` encoding to use `Uri.encodeComponent` (`%20` instead of `+`) with `cc`/`bcc` and aggregated `params.resolvedItems`.
* **Example**: Refactored the example app with `xue_hua_adaptive_sliding_layout`, `xue_hua_file_operations`, and `signal_wire`, plus updated widget tests.

## 1.0.7

* iOS: expand smoke/UI integration_test coverage and flutter drive; verified on ios17/18/26/27.

## 1.0.6

* Android: clipboard copies text, URLs, files, and memory items (was text-only); advertise and implement `fileExplorer` reveal/open.
* Android: flutter_driver + integration smoke across API 28/30/34/36; skip modal systemSheet paths in automation.

## 1.0.5

* macOS: `getCapabilities` returns ShareTargetService wire names (`mail`, `airDrop`, …) instead of raw NSSharingService identifiers.
* iOS: clipboard target copies text, URLs, files, and memory items (was text-only).
* macOS/iOS: flutter_driver + smoke/UI integration coverage; skip modal systemSheet paths in automation.

## 1.0.4

* Windows: fix OpenClipboard UI-thread deadlock; systemSheet text uses clipboard fallback (mailto only for mail target).
* Windows: flutter_driver + example UI integration coverage; expand smoke tests (memory / fileExplorer / systemSheet).
## 1.0.3

* Linux: add flutter_driver example suite and example UI integration coverage.
* Example: ValueKeys, Cleanup Temp Files action, fix BuildContext async lint.
* Linux CMake: set DOWNLOAD_EXTRACT_TIMESTAMP for googletest FetchContent.

## 1.0.2

* Linux: bump googletest to v1.15.2 so builds work with CMake 4.x.
* Add Linux share smoke integration test (linux_share_smoke_test.dart).

## 1.0.1

* Windows: bump googletest to v1.15.2 so builds work with CMake 4.x (Visual Studio).
* Add Windows share smoke integration test (windows_share_smoke_test.dart).

## 1.0.0

* Initial official release of `xue_hua_navite_share` by Matkurban (`3496354336@qq.com`).
* Full 6-platform native sharing support across Android, iOS, macOS, Windows, Linux, and Web:
  * Share plain text, rich subject/title metadata, and URIs/URLs with custom preview thumbnails.
  * Share single and multiple local files (`ShareItem.file`) and in-memory binary streams (`ShareItem.memory`).
  * Support popover anchor positioning (`ShareAnchorRect` and `SharePreferredEdge`) for iPadOS and macOS.
  * Support excluding specific system activities (`ShareActivityType` and custom component/service identifiers).
  * Support direct targeted service sharing (`ShareTargetService`: AirDrop, Mail, Messages, Notes, Reminders, Safari Reading List, System Clipboard, File Manager reveal, etc.).
  * Support accurate completion status and chosen target activity callback (`ShareResult` & `ShareResultStatus`).
  * Support runtime capability discovery (`getCapabilities()`, `canShare()`) and temporary file cache cleanup (`cleanupTempFiles()`).
  * Ship standard Dart package skill under `skills/xue_hua_navite_share-usage/SKILL.md`.

