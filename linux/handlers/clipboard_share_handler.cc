#include "handlers/clipboard_share_handler.h"

#include <gtk/gtk.h>

namespace xue_hua_navite_share {

bool ClipboardShareHandler::CopyText(const std::string& text) {
  if (text.empty()) {
    return false;
  }
  GtkClipboard* clipboard = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
  if (!clipboard) {
    return false;
  }
  gtk_clipboard_set_text(clipboard, text.c_str(),
                         static_cast<gint>(text.size()));
  gtk_clipboard_store(clipboard);
  return true;
}

}  // namespace xue_hua_navite_share
