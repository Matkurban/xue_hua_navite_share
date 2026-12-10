#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_FILE_MANAGER_HANDLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_FILE_MANAGER_HANDLER_H_

#include <string>
#include <vector>

namespace xue_hua_navite_share {

/// Reveals local files in the Linux desktop file manager via D-Bus or GIO fallback.
class FileManagerHandler {
 public:
  static bool RevealFiles(const std::vector<std::string>& file_paths);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_FILE_MANAGER_HANDLER_H_
