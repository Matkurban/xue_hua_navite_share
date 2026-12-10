package com.kurban.xue_hua_navite_share.model

/**
 * Factory helper for constructing uniform `ShareResult` platform channel response maps.
 */
object ShareResultPayload {
    fun success(
        selectedActivityType: String? = null,
        message: String? = null
    ): Map<String, Any?> = build("success", selectedActivityType, message)

    fun dismissed(
        selectedActivityType: String? = null,
        message: String? = null
    ): Map<String, Any?> = build("dismissed", selectedActivityType, message)

    fun fallbackExecuted(
        selectedActivityType: String? = null,
        message: String? = null
    ): Map<String, Any?> = build("fallbackExecuted", selectedActivityType, message)

    fun unavailable(message: String): Map<String, Any?> =
        build("unavailable", null, message)

    fun error(message: String): Map<String, Any?> =
        build("error", null, message)

    private fun build(
        status: String,
        selectedActivityType: String?,
        message: String?
    ): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        map["status"] = status
        if (selectedActivityType != null) {
            map["selectedActivityType"] = selectedActivityType
        }
        if (message != null) {
            map["message"] = message
        }
        return map
    }
}
