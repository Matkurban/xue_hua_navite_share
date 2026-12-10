#include "handlers/mail_share_handler.h"

#include <gio/gio.h>
#include <glib.h>

#include <string>
#include <vector>

namespace xue_hua_navite_share {

namespace {

std::string JoinComma(const std::vector<std::string>& items) {
  std::string out;
  for (size_t i = 0; i < items.size(); ++i) {
    if (i > 0) {
      out += ",";
    }
    out += items[i];
  }
  return out;
}

}  // namespace

bool MailShareHandler::Launch(const SharePayload& payload) {
  std::string recipients = JoinComma(payload.email_recipients);
  std::vector<std::string> query_pairs;

  if (!payload.subject.empty()) {
    g_autofree gchar* escaped =
        g_uri_escape_string(payload.subject.c_str(), nullptr, FALSE);
    query_pairs.emplace_back(std::string("subject=") + escaped);
  }
  if (!payload.combined_text.empty()) {
    g_autofree gchar* escaped =
        g_uri_escape_string(payload.combined_text.c_str(), nullptr, FALSE);
    query_pairs.emplace_back(std::string("body=") + escaped);
  }
  if (!payload.cc_recipients.empty()) {
    std::string cc = JoinComma(payload.cc_recipients);
    g_autofree gchar* escaped =
        g_uri_escape_string(cc.c_str(), nullptr, FALSE);
    query_pairs.emplace_back(std::string("cc=") + escaped);
  }
  if (!payload.bcc_recipients.empty()) {
    std::string bcc = JoinComma(payload.bcc_recipients);
    g_autofree gchar* escaped =
        g_uri_escape_string(bcc.c_str(), nullptr, FALSE);
    query_pairs.emplace_back(std::string("bcc=") + escaped);
  }

  std::string mailto_uri = "mailto:" + recipients;
  if (!query_pairs.empty()) {
    mailto_uri += "?";
    for (size_t i = 0; i < query_pairs.size(); ++i) {
      if (i > 0) {
        mailto_uri += "&";
      }
      mailto_uri += query_pairs[i];
    }
  }

  return g_app_info_launch_default_for_uri(mailto_uri.c_str(), nullptr,
                                           nullptr);
}

}  // namespace xue_hua_navite_share
