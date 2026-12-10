#include "handlers/mail_share_handler.h"

#include <shellapi.h>

#include <sstream>
#include <string>
#include <vector>

#include "utils/encoding_utils.h"

namespace xue_hua_navite_share {

namespace {

std::string JoinComma(const std::vector<std::string>& items) {
  std::ostringstream oss;
  for (size_t i = 0; i < items.size(); ++i) {
    if (i > 0) {
      oss << ",";
    }
    oss << items[i];
  }
  return oss.str();
}

}  // namespace

bool MailShareHandler::Launch(HWND hwnd, const SharePayload& payload) {
  std::string recipients = JoinComma(payload.email_recipients);
  std::vector<std::string> query_pairs;

  if (!payload.subject.empty()) {
    query_pairs.push_back("subject=" +
                          EncodingUtils::UriEncode(payload.subject));
  }
  if (!payload.combined_text.empty()) {
    query_pairs.push_back("body=" +
                          EncodingUtils::UriEncode(payload.combined_text));
  }
  if (!payload.cc_recipients.empty()) {
    query_pairs.push_back("cc=" +
                          EncodingUtils::UriEncode(JoinComma(payload.cc_recipients)));
  }
  if (!payload.bcc_recipients.empty()) {
    query_pairs.push_back("bcc=" +
                          EncodingUtils::UriEncode(JoinComma(payload.bcc_recipients)));
  }

  std::ostringstream uri;
  uri << "mailto:" << recipients;
  if (!query_pairs.empty()) {
    uri << "?";
    for (size_t i = 0; i < query_pairs.size(); ++i) {
      if (i > 0) {
        uri << "&";
      }
      uri << query_pairs[i];
    }
  }

  std::wstring wide_mailto = EncodingUtils::Utf8ToWide(uri.str());
  HINSTANCE inst = ShellExecuteW(hwnd, L"open", wide_mailto.c_str(), nullptr,
                                 nullptr, SW_SHOWNORMAL);
  return reinterpret_cast<INT_PTR>(inst) > 32;
}

}  // namespace xue_hua_navite_share
