package com.kurban.xue_hua_navite_share.handler

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import com.kurban.xue_hua_navite_share.model.SharePayload
import com.kurban.xue_hua_navite_share.model.ShareResultPayload
import io.flutter.plugin.common.MethodChannel.Result
import androidx.core.net.toUri

/**
 * Handles direct targeted Android intents for `mail`, `messages`, and `fileExplorer`.
 */
class DirectIntentShareHandler {
    fun handleMail(context: Context, payload: SharePayload, result: Result) {
        val recipients = payload.emailRecipients.joinToString(",")
        val intent = Intent(Intent.ACTION_SENDTO).apply {
            data = "mailto:$recipients".toUri()
            putExtra(Intent.EXTRA_SUBJECT, payload.subject ?: payload.title ?: "")
            putExtra(Intent.EXTRA_TEXT, payload.combinedText)
            if (payload.emailRecipients.isNotEmpty()) {
                putExtra(Intent.EXTRA_EMAIL, payload.emailRecipients.toTypedArray())
            }
            if (payload.ccRecipients.isNotEmpty()) {
                putExtra(Intent.EXTRA_CC, payload.ccRecipients.toTypedArray())
            }
            if (payload.bccRecipients.isNotEmpty()) {
                putExtra(Intent.EXTRA_BCC, payload.bccRecipients.toTypedArray())
            }
            if (context !is Activity) {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }
        try {
            context.startActivity(intent)
            result.success(
                ShareResultPayload.success(
                    selectedActivityType = "mailto",
                    message = "Opened Android email client."
                )
            )
        } catch (e: Exception) {
            result.success(
                ShareResultPayload.unavailable(
                    "No email client available on device: ${e.localizedMessage ?: e.javaClass.simpleName}"
                )
            )
        }
    }

    fun handleMessages(context: Context, payload: SharePayload, result: Result) {
        val intent = Intent(Intent.ACTION_SENDTO).apply {
            data = "smsto:".toUri()
            putExtra("sms_body", payload.combinedText)
            if (context !is Activity) {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }
        try {
            context.startActivity(intent)
            result.success(
                ShareResultPayload.success(
                    selectedActivityType = "messages",
                    message = "Opened Android SMS/Messages composer."
                )
            )
        } catch (e: Exception) {
            result.success(
                ShareResultPayload.unavailable(
                    "No SMS/Messages app available: ${e.localizedMessage ?: e.javaClass.simpleName}"
                )
            )
        }
    }

    fun handleFileExplorer(context: Context, payload: SharePayload, result: Result) {
        try {
            val viewUri = payload.fileUris.firstOrNull()
            if (viewUri == null) {
                result.success(
                    ShareResultPayload.unavailable(
                        "No local/memory file available for Android file explorer reveal."
                    )
                )
                return
            }

            val mimeType = payload.fileMimeTypes.firstOrNull() ?: "*/*"
            val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(viewUri, mimeType)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }

            val resolved = context.packageManager.queryIntentActivities(
                viewIntent,
                PackageManager.MATCH_DEFAULT_ONLY
            )
            if (resolved.isEmpty()) {
                result.success(
                    ShareResultPayload.unavailable(
                        "No Android app available to open/reveal the shared file."
                    )
                )
                return
            }

            for (info in resolved) {
                context.grantUriPermission(
                    info.activityInfo.packageName,
                    viewUri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            }

            val chooser = Intent.createChooser(viewIntent, payload.title)
            chooser.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            if (context !is Activity) {
                chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(chooser)
            result.success(
                ShareResultPayload.success(
                    selectedActivityType = "fileExplorer",
                    message = "Opened Android viewer/chooser for shared file."
                )
            )
        } catch (e: Exception) {
            result.success(
                ShareResultPayload.error(
                    "Android fileExplorer failed: ${e.localizedMessage ?: e.javaClass.simpleName}"
                )
            )
        }
    }
}
