#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_MAIL_SHARE_HANDLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_MAIL_SHARE_HANDLER_H_

#include "models/share_payload.h"

namespace xue_hua_navite_share {

/// Launches the default Linux email client via `mailto:` with recipients, CC, BCC, subject, and body.
class MailShareHandler {
 public:
  static bool Launch(const SharePayload& payload);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_MAIL_SHARE_HANDLER_H_
