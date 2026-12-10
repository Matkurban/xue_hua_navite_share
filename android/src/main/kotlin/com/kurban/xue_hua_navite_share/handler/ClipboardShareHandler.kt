package com.kurban.xue_hua_navite_share.handler

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.kurban.xue_hua_navite_share.model.SharePayload
import com.kurban.xue_hua_navite_share.model.ShareResultPayload
import io.flutter.plugin.common.MethodChannel.Result

/**
 * Handles copying shared text, URLs, and file URIs to the Android system clipboard.
 */
class ClipboardShareHandler {
    fun handle(
        context: Context,
        payload: SharePayload,
        result: Result,
        isFallback: Boolean
    ) {
        val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
        if (clipboard == null) {
            result.success(
                ShareResultPayload.unavailable("Android ClipboardManager is unavailable.")
            )
            return
        }

        val label = payload.title ?: payload.subject ?: "Shared Content"
        val uris = ArrayList<Uri>()
        uris.addAll(payload.urlUris)
        uris.addAll(payload.fileUris)

        val textParts = payload.textParts.filter { text ->
            payload.urlUris.none { it.toString() == text }
        }

        if (textParts.isEmpty() && uris.isEmpty()) {
            result.success(
                ShareResultPayload.error("No valid content to copy to Android clipboard.")
            )
            return
        }

        val clip: ClipData = when {
            textParts.isNotEmpty() && uris.isEmpty() -> {
                ClipData.newPlainText(label, textParts.joinToString("\n"))
            }

            textParts.isEmpty() && uris.isNotEmpty() -> {
                val first = uris.first()
                val base = ClipData.newUri(context.contentResolver, label, first)
                for (i in 1 until uris.size) {
                    base.addItem(ClipData.Item(uris[i]))
                }
                base
            }

            else -> {
                val base = ClipData.newPlainText(label, textParts.joinToString("\n"))
                for (uri in uris) {
                    base.addItem(ClipData.Item(uri))
                }
                base
            }
        }

        for (uri in payload.fileUris) {
            try {
                context.grantUriPermission(
                    "com.android.systemui",
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            } catch (_: Exception) {
            }
        }

        clipboard.setPrimaryClip(clip)
        if (isFallback) {
            result.success(
                ShareResultPayload.fallbackExecuted(
                    selectedActivityType = "systemClipboard",
                    message = "Copied content to Android system clipboard."
                )
            )
        } else {
            result.success(
                ShareResultPayload.success(
                    selectedActivityType = "systemClipboard",
                    message = "Copied content to Android system clipboard."
                )
            )
        }
    }
}
