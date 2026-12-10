#include "models/share_payload.h"

#include <algorithm>
#include <filesystem>
#include <sstream>

#include "utils/encoding_utils.h"
#include "utils/temp_file_store.h"

namespace xue_hua_navite_share {

namespace {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

std::string GetStringArg(const EncodableMap& map, const std::string& key) {
  auto it = map.find(EncodableValue(key));
  if (it != map.end() && std::holds_alternative<std::string>(it->second)) {
    return std::get<std::string>(it->second);
  }
  return "";
}

bool GetBoolArg(const EncodableMap& map,
                const std::string& key,
                bool default_val) {
  auto it = map.find(EncodableValue(key));
  if (it != map.end() && std::holds_alternative<bool>(it->second)) {
    return std::get<bool>(it->second);
  }
  return default_val;
}

std::vector<std::string> GetStringListArg(const EncodableMap& map,
                                          const std::string& key) {
  std::vector<std::string> values;
  auto it = map.find(EncodableValue(key));
  if (it != map.end() && std::holds_alternative<EncodableList>(it->second)) {
    for (const auto& entry : std::get<EncodableList>(it->second)) {
      if (std::holds_alternative<std::string>(entry)) {
        const auto& str = std::get<std::string>(entry);
        if (!str.empty()) {
          values.push_back(str);
        }
      }
    }
  }
  return values;
}

void AppendUniqueText(std::vector<std::string>& parts,
                      const std::string& value) {
  if (value.empty()) {
    return;
  }
  if (std::find(parts.begin(), parts.end(), value) == parts.end()) {
    parts.push_back(value);
  }
}

}  // namespace

SharePayload SharePayload::FromArguments(const EncodableMap& args) {
  SharePayload payload;
  payload.target_service = GetStringArg(args, "targetService");
  if (payload.target_service.empty()) {
    payload.target_service = "systemSheet";
  }
  payload.subject = GetStringArg(args, "subject");
  payload.title = GetStringArg(args, "title");
  if (payload.subject.empty()) {
    payload.subject = payload.title;
  }
  payload.fallback_to_clipboard =
      GetBoolArg(args, "fallbackToClipboard", true);
  payload.email_recipients = GetStringListArg(args, "emailRecipients");
  payload.cc_recipients = GetStringListArg(args, "ccRecipients");
  payload.bcc_recipients = GetStringListArg(args, "bccRecipients");

  std::vector<std::string> text_parts;
  auto items_it = args.find(EncodableValue("items"));
  if (items_it != args.end() &&
      std::holds_alternative<EncodableList>(items_it->second)) {
    const auto& raw_items = std::get<EncodableList>(items_it->second);
    for (const auto& raw_val : raw_items) {
      if (!std::holds_alternative<EncodableMap>(raw_val)) {
        continue;
      }
      const auto& item_map = std::get<EncodableMap>(raw_val);
      std::string type = GetStringArg(item_map, "type");
      if (type == "text") {
        AppendUniqueText(text_parts, GetStringArg(item_map, "text"));
      } else if (type == "url") {
        AppendUniqueText(text_parts, GetStringArg(item_map, "text"));
        AppendUniqueText(text_parts, GetStringArg(item_map, "uri"));
      } else if (type == "memory") {
        auto bytes_it = item_map.find(EncodableValue("bytes"));
        if (bytes_it != item_map.end() &&
            std::holds_alternative<std::vector<uint8_t>>(bytes_it->second)) {
          const auto& bytes =
              std::get<std::vector<uint8_t>>(bytes_it->second);
          if (!bytes.empty()) {
            std::string file_name = GetStringArg(item_map, "fileName");
            std::wstring temp_path =
                TempFileStore::WriteMemoryTempFile(bytes, file_name);
            if (!temp_path.empty()) {
              payload.file_paths.push_back(temp_path);
            }
          }
        }
      } else {
        std::string path = GetStringArg(item_map, "filePath");
        if (!path.empty()) {
          std::wstring wpath = EncodingUtils::Utf8ToWide(path);
          if (std::filesystem::exists(wpath)) {
            payload.file_paths.push_back(wpath);
          }
        }
      }
    }
  }

  std::string top_text = GetStringArg(args, "text");
  if (!top_text.empty() &&
      std::find(text_parts.begin(), text_parts.end(), top_text) ==
          text_parts.end()) {
    text_parts.insert(text_parts.begin(), top_text);
  }
  AppendUniqueText(text_parts, GetStringArg(args, "uri"));

  std::ostringstream joined;
  for (size_t i = 0; i < text_parts.size(); ++i) {
    if (i > 0) {
      joined << "\r\n";
    }
    joined << text_parts[i];
  }
  payload.combined_text = joined.str();
  return payload;
}

}  // namespace xue_hua_navite_share
