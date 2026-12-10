#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_SHARE_PAYLOAD_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_SHARE_PAYLOAD_H_

#include <flutter_linux/flutter_linux.h>

#include <string>
#include <vector>

namespace xue_hua_navite_share {

/// Parsed cross-platform share request payload for Linux handlers.
struct SharePayload {
  std::string target_service = "systemSheet";
  std::string subject;
  std::string title;
  std::string combined_text;
  std::vector<std::string> file_paths;
  std::vector<std::string> email_recipients;
  std::vector<std::string> cc_recipients;
  std::vector<std::string> bcc_recipients;
  bool fallback_to_clipboard = true;

  static SharePayload FromArguments(FlValue* args);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_SHARE_PAYLOAD_H_
