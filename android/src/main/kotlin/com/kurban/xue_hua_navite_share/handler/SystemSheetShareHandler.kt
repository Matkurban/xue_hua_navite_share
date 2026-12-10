package com.kurban.xue_hua_navite_share.handler

import android.app.Activity
import android.app.PendingIntent
import android.content.ClipData
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentSender
import android.content.pm.PackageManager
import android.os.Build
import com.kurban.xue_hua_navite_share.model.SharePayload
import com.kurban.xue_hua_navite_share.model.ShareResultPayload
import com.kurban.xue_hua_navite_share.receiver.ChooserTargetReceiver
import com.kurban.xue_hua_navite_share.util.ShareMimeResolver
import io.flutter.plugin.common.MethodChannel.Result

/**
 * Handles Android system share sheet (`Intent.createChooser`) invocation, URI permission grants,
 * component exclusions, and explicit `ChooserTargetReceiver` target tracking.
 */
class SystemSheetShareHandler {
    private var pendingShareResult: Result? = null
    private var chosenComponentName: String? = null

    fun handle(
        applicationContext: Context,
        activity: Activity?,
        payload: SharePayload,
        result: Result
    ) {
        if (payload.fileUris.isEmpty() && payload.combinedText.isEmpty()) {
            result.success(
                ShareResultPayload.error("No valid files, text, or URLs found to share.")
            )
            return
        }

        try {
            val shareIntent = buildShareIntent(payload)
            val chooserTitle = payload.title ?: payload.subject
            val intentSender = buildChooserCallbackSender(applicationContext)
            val chooserIntent = Intent.createChooser(shareIntent, chooserTitle, intentSender)

            val excludedComponents = payload.excludedCustomActivityIdentifiers
                .mapNotNull { rawId ->
                    if (rawId.contains("/")) {
                        ComponentName.unflattenFromString(rawId)
                    } else {
                        null
                    }
                }
                .toTypedArray()
            if (excludedComponents.isNotEmpty()) {
                chooserIntent.putExtra(Intent.EXTRA_EXCLUDE_COMPONENTS, excludedComponents)
            }

            if (payload.fileUris.isNotEmpty()) {
                chooserIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                val resInfoList = applicationContext.packageManager.queryIntentActivities(
                    shareIntent,
                    PackageManager.MATCH_DEFAULT_ONLY
                )
                for (resolveInfo in resInfoList) {
                    val packageName = resolveInfo.activityInfo.packageName
                    for (uri in payload.fileUris) {
                        applicationContext.grantUriPermission(
                            packageName,
                            uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION
                        )
                    }
                }
            }

            if (activity != null) {
                pendingShareResult?.success(
                    ShareResultPayload.dismissed(
                        message = "Superseded by a newer share request."
                    )
                )
                pendingShareResult = result
                chosenComponentName = null
                ChooserTargetReceiver.setCallback { component ->
                    chosenComponentName = component
                }
                activity.startActivityForResult(chooserIntent, SHARE_REQUEST_CODE)
            } else {
                chooserIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                applicationContext.startActivity(chooserIntent)
                result.success(
                    ShareResultPayload.success(
                        selectedActivityType = "android.intent.chooser",
                        message = "Launched system share chooser from application context."
                    )
                )
            }
        } catch (e: Exception) {
            if (pendingShareResult === result) {
                pendingShareResult = null
            }
            chosenComponentName = null
            ChooserTargetReceiver.clearCallback()
            result.success(
                ShareResultPayload.error(
                    "Android share failed: ${e.localizedMessage ?: e.javaClass.simpleName}"
                )
            )
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != SHARE_REQUEST_CODE) {
            return false
        }
        val pending = pendingShareResult ?: return false
        pendingShareResult = null

        val chosen = chosenComponentName
        chosenComponentName = null
        ChooserTargetReceiver.clearCallback()

        if (chosen != null || resultCode == Activity.RESULT_OK) {
            pending.success(
                ShareResultPayload.success(
                    selectedActivityType = chosen ?: "android.intent.chooser",
                    message = "Share completed on Android."
                )
            )
        } else {
            pending.success(
                ShareResultPayload.dismissed(
                    message = "User dismissed the Android share sheet."
                )
            )
        }
        return true
    }

    fun dispose() {
        ChooserTargetReceiver.clearCallback()
        chosenComponentName = null
        val pending = pendingShareResult
        pendingShareResult = null
        pending?.success(
            ShareResultPayload.dismissed(
                message = "Flutter engine detached before share completed."
            )
        )
    }

    private fun buildShareIntent(payload: SharePayload): Intent {
        return Intent().apply {
            when {
                payload.fileUris.isEmpty() -> {
                    action = Intent.ACTION_SEND
                    type = "text/plain"
                }

                payload.fileUris.size == 1 -> {
                    action = Intent.ACTION_SEND
                    type = payload.mimeTypes.firstOrNull() ?: "*/*"
                    putExtra(Intent.EXTRA_STREAM, payload.fileUris.first())
                    clipData = ClipData.newRawUri(null, payload.fileUris.first())
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }

                else -> {
                    action = Intent.ACTION_SEND_MULTIPLE
                    type = ShareMimeResolver.resolveCommonMimeType(payload.mimeTypes)
                    putParcelableArrayListExtra(Intent.EXTRA_STREAM, payload.fileUris)
                    val clip = ClipData.newRawUri(null, payload.fileUris.first())
                    for (i in 1 until payload.fileUris.size) {
                        clip.addItem(ClipData.Item(payload.fileUris[i]))
                    }
                    clipData = clip
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
            }

            if (payload.combinedText.isNotEmpty()) {
                putExtra(Intent.EXTRA_TEXT, payload.combinedText)
            }
            if (!payload.subject.isNullOrBlank()) {
                putExtra(Intent.EXTRA_SUBJECT, payload.subject)
            }
            if (!payload.title.isNullOrBlank()) {
                putExtra(Intent.EXTRA_TITLE, payload.title)
            }
            if (payload.emailRecipients.isNotEmpty()) {
                putExtra(Intent.EXTRA_EMAIL, payload.emailRecipients.toTypedArray())
            }
            if (payload.ccRecipients.isNotEmpty()) {
                putExtra(Intent.EXTRA_CC, payload.ccRecipients.toTypedArray())
            }
            if (payload.bccRecipients.isNotEmpty()) {
                putExtra(Intent.EXTRA_BCC, payload.bccRecipients.toTypedArray())
            }
            if (payload.targetService == "custom" && !payload.customServiceName.isNullOrBlank()) {
                setPackage(payload.customServiceName)
            }
        }
    }

    private fun buildChooserCallbackSender(applicationContext: Context): IntentSender {
        val callbackIntent = Intent(applicationContext, ChooserTargetReceiver::class.java)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = PendingIntent.getBroadcast(
            applicationContext,
            SHARE_REQUEST_CODE,
            callbackIntent,
            flags
        )
        return pendingIntent.intentSender
    }

    companion object {
        private const val SHARE_REQUEST_CODE = 0x5848
    }
}
