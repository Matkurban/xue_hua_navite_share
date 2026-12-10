package com.kurban.xue_hua_navite_share.model

import android.content.Context
import android.net.Uri
import com.kurban.xue_hua_navite_share.XueHuaShareFileProvider
import com.kurban.xue_hua_navite_share.util.ShareTempFileStore
import java.io.File
import java.util.UUID
import androidx.core.net.toUri

/**
 * Parsed cross-platform share request payload for Android handlers.
 */
data class SharePayload(
    val targetService: String,
    val customServiceName: String?,
    val subject: String?,
    val title: String?,
    val textParts: List<String>,
    val combinedText: String,
    val fileUris: ArrayList<Uri>,
    val fileMimeTypes: List<String>,
    val mimeTypes: Set<String>,
    val urlUris: List<Uri>,
    val emailRecipients: List<String>,
    val ccRecipients: List<String>,
    val bccRecipients: List<String>,
    val excludedCustomActivityIdentifiers: List<String>,
    val fallbackToClipboard: Boolean
) {
    companion object {
        fun fromArguments(context: Context, args: Map<*, *>): SharePayload {
            val targetService = (args["targetService"] as? String) ?: "systemSheet"
            val customServiceName = args["customServiceName"] as? String
            val subject = args["subject"] as? String
            val title = args["title"] as? String
            val fallbackToClipboard = (args["fallbackToClipboard"] as? Boolean) ?: true

            val rawItems = (args["items"] as? List<*>) ?: emptyList<Any?>()
            val fileUris = ArrayList<Uri>()
            val fileMimeTypes = ArrayList<String>()
            val mimeTypes = LinkedHashSet<String>()
            val textParts = ArrayList<String>()
            val urlUris = ArrayList<Uri>()

            for (raw in rawItems) {
                val item = raw as? Map<*, *> ?: continue
                val type = item["type"] as? String ?: "file"
                val itemMime = item["mimeType"] as? String
                val itemFileName = item["fileName"] as? String

                when (type) {
                    "text" -> {
                        val txt = item["text"] as? String
                        if (!txt.isNullOrBlank() && !textParts.contains(txt)) {
                            textParts.add(txt)
                        }
                    }

                    "url" -> {
                        val msg = item["text"] as? String
                        val uriStr = item["uri"] as? String
                        if (!msg.isNullOrBlank() && !textParts.contains(msg)) {
                            textParts.add(msg)
                        }
                        if (!uriStr.isNullOrBlank()) {
                            if (!textParts.contains(uriStr)) {
                                textParts.add(uriStr)
                            }
                            urlUris.add(uriStr.toUri())
                        }
                    }

                    "memory" -> {
                        val bytes = coerceByteArray(item["bytes"])
                        if (bytes != null && bytes.isNotEmpty()) {
                            val resolvedName = itemFileName ?: "shared_${UUID.randomUUID()}.bin"
                            val tempFile = ShareTempFileStore.writeTempFile(
                                context,
                                bytes,
                                resolvedName
                            )
                            val resolvedMime = itemMime ?: "application/octet-stream"
                            val uri = XueHuaShareFileProvider.getUriForFile(
                                context,
                                tempFile,
                                displayName = resolvedName,
                                mimeType = resolvedMime
                            )
                            fileUris.add(uri)
                            fileMimeTypes.add(resolvedMime)
                            mimeTypes.add(resolvedMime)
                        }
                    }

                    else -> {
                        val filePath = item["filePath"] as? String
                        if (!filePath.isNullOrBlank()) {
                            val file = File(filePath)
                            if (file.exists()) {
                                val resolvedMime = itemMime ?: "*/*"
                                val uri = XueHuaShareFileProvider.getUriForFile(
                                    context,
                                    file,
                                    displayName = itemFileName ?: file.name,
                                    mimeType = itemMime
                                )
                                fileUris.add(uri)
                                fileMimeTypes.add(resolvedMime)
                                mimeTypes.add(resolvedMime)
                            }
                        }
                    }
                }
            }

            val topText = args["text"] as? String
            if (!topText.isNullOrBlank() && !textParts.contains(topText)) {
                textParts.add(0, topText)
            }
            val topUri = args["uri"] as? String
            if (!topUri.isNullOrBlank()) {
                if (!textParts.contains(topUri)) {
                    textParts.add(topUri)
                }
                val parsed = topUri.toUri()
                if (!urlUris.contains(parsed)) {
                    urlUris.add(parsed)
                }
            }

            val emailRecipients = extractStringList(args["emailRecipients"])
            val ccRecipients = extractStringList(args["ccRecipients"])
            val bccRecipients = extractStringList(args["bccRecipients"])
            val excludedIds = extractStringList(args["excludedCustomActivityIdentifiers"])

            return SharePayload(
                targetService = targetService,
                customServiceName = customServiceName,
                subject = subject,
                title = title,
                textParts = textParts,
                combinedText = textParts.joinToString("\n").trim(),
                fileUris = fileUris,
                fileMimeTypes = fileMimeTypes,
                mimeTypes = mimeTypes,
                urlUris = urlUris,
                emailRecipients = emailRecipients,
                ccRecipients = ccRecipients,
                bccRecipients = bccRecipients,
                excludedCustomActivityIdentifiers = excludedIds,
                fallbackToClipboard = fallbackToClipboard
            )
        }

        fun coerceByteArray(value: Any?): ByteArray? {
            return when (value) {
                is ByteArray -> value
                is List<*> -> {
                    val out = ByteArray(value.size)
                    for (i in value.indices) {
                        val n = value[i] as? Number ?: return null
                        out[i] = n.toByte()
                    }
                    out
                }

                else -> null
            }
        }

        private fun extractStringList(raw: Any?): List<String> {
            return (raw as? List<*>)
                ?.mapNotNull { it?.toString()?.trim() }
                ?.filter { it.isNotEmpty() }
                ?: emptyList()
        }
    }
}
