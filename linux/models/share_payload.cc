#include "models/share_payload.h"

#include <glib.h>

#include <algorithm>
#include <cstring>

#include "utils/temp_file_store.h"

namespace xue_hua_navite_share {

namespace {

const gchar* LookupString(FlValue* map, const char* key) {
  if (!map || fl_value_get_type(map) != FL_VALUE_TYPE_MAP) {
    return nullptr;
  }
  FlValue* val = fl_value_lookup_string(map, key);
  if (val && fl_value_get_type(val) == FL_VALUE_TYPE_STRING) {
    return fl_value_get_string(val);
  }
  return nullptr;
}

bool LookupBool(FlValue* map, const char* key, bool default_value) {
  if (!map || fl_value_get_type(map) != FL_VALUE_TYPE_MAP) {
    return default_value;
  }
  FlValue* val = fl_value_lookup_string(map, key);
  if (val && fl_value_get_type(val) == FL_VALUE_TYPE_BOOL) {
    return fl_value_get_bool(val);
  }
  return default_value;
}

std::vector<std::string> LookupStringList(FlValue* map, const char* key) {
  std::vector<std::string> values;
  if (!map || fl_value_get_type(map) != FL_VALUE_TYPE_MAP) {
    return values;
  }
  FlValue* list = fl_value_lookup_string(map, key);
  if (!list || fl_value_get_type(list) != FL_VALUE_TYPE_LIST) {
    return values;
  }
  size_t len = fl_value_get_length(list);
  for (size_t i = 0; i < len; ++i) {
    FlValue* item = fl_value_get_list_value(list, i);
    if (item && fl_value_get_type(item) == FL_VALUE_TYPE_STRING) {
      const gchar* str = fl_value_get_string(item);
      if (str && std::strlen(str) > 0) {
        values.emplace_back(str);
      }
    }
  }
  return values;
}

void AppendUniqueText(std::vector<std::string>& parts, const gchar* raw) {
  if (!raw || std::strlen(raw) == 0) {
    return;
  }
  std::string value(raw);
  if (std::find(parts.begin(), parts.end(), value) == parts.end()) {
    parts.push_back(std::move(value));
  }
}

}  // namespace

SharePayload SharePayload::FromArguments(FlValue* args) {
  SharePayload payload;
  const gchar* target_raw = LookupString(args, "targetService");
  payload.target_service = target_raw ? target_raw : "systemSheet";

  const gchar* subject_raw = LookupString(args, "subject");
  const gchar* title_raw = LookupString(args, "title");
  payload.subject = subject_raw ? subject_raw : "";
  payload.title = title_raw ? title_raw : "";
  if (payload.subject.empty()) {
    payload.subject = payload.title;
  }

  payload.fallback_to_clipboard = LookupBool(args, "fallbackToClipboard", true);
  payload.email_recipients = LookupStringList(args, "emailRecipients");
  payload.cc_recipients = LookupStringList(args, "ccRecipients");
  payload.bcc_recipients = LookupStringList(args, "bccRecipients");

  std::vector<std::string> text_parts;
  FlValue* items = fl_value_lookup_string(args, "items");
  if (items && fl_value_get_type(items) == FL_VALUE_TYPE_LIST) {
    size_t len = fl_value_get_length(items);
    for (size_t i = 0; i < len; ++i) {
      FlValue* item = fl_value_get_list_value(items, i);
      if (!item || fl_value_get_type(item) != FL_VALUE_TYPE_MAP) {
        continue;
      }

      const gchar* type_c = LookupString(item, "type");
      std::string type = type_c ? type_c : "file";

      if (type == "text") {
        AppendUniqueText(text_parts, LookupString(item, "text"));
      } else if (type == "url") {
        AppendUniqueText(text_parts, LookupString(item, "text"));
        AppendUniqueText(text_parts, LookupString(item, "uri"));
      } else if (type == "memory") {
        FlValue* bytes_val = fl_value_lookup_string(item, "bytes");
        if (bytes_val &&
            fl_value_get_type(bytes_val) == FL_VALUE_TYPE_UINT8_LIST) {
          const uint8_t* bytes = fl_value_get_uint8_list(bytes_val);
          size_t byte_len = fl_value_get_length(bytes_val);
          if (byte_len > 0) {
            const gchar* file_name = LookupString(item, "fileName");
            std::string temp_path =
                TempFileStore::WriteMemoryTempFile(bytes, byte_len, file_name);
            if (!temp_path.empty()) {
              payload.file_paths.push_back(std::move(temp_path));
            }
          }
        }
      } else {
        const gchar* path = LookupString(item, "filePath");
        if (path && g_file_test(path, G_FILE_TEST_EXISTS)) {
          payload.file_paths.emplace_back(path);
        }
      }
    }
  }

  const gchar* top_text = LookupString(args, "text");
  if (top_text && std::strlen(top_text) > 0) {
    std::string top_text_str(top_text);
    if (std::find(text_parts.begin(), text_parts.end(), top_text_str) ==
        text_parts.end()) {
      text_parts.insert(text_parts.begin(), std::move(top_text_str));
    }
  }
  AppendUniqueText(text_parts, LookupString(args, "uri"));

  for (size_t i = 0; i < text_parts.size(); ++i) {
    if (i > 0) {
      payload.combined_text += "\n";
    }
    payload.combined_text += text_parts[i];
  }

  return payload;
}

}  // namespace xue_hua_navite_share
