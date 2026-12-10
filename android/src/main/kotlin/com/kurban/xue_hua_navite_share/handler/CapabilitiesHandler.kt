package com.kurban.xue_hua_navite_share.handler

import android.os.Build
import io.flutter.plugin.common.MethodChannel.Result

/**
 * Reports Android platform capabilities for `xue_hua_navite_share`.
 */
class CapabilitiesHandler {
    fun handle(result: Result) {
        result.success(
            mapOf(
                "platform" to "android",
                "supportsSystemShareSheet" to true,
                "supportsFileSharing" to true,
                "supportsMultipleFiles" to true,
                "supportsMemoryBytesSharing" to true,
                "supportsTargetedServices" to true,
                "supportsAnchorPopover" to false,
                "supportsExcludedActivities" to (true),
                "supportsChosenTargetCallback" to true,
                "availableServices" to listOf(
                    "systemSheet",
                    "mail",
                    "messages",
                    "systemClipboard",
                    "fileExplorer",
                    "custom"
                )
            )
        )
    }
}
