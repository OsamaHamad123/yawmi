package com.osamahamad.yawmi.widget

import org.json.JSONException
import org.json.JSONObject

/**
 * The payload the Dart side writes (lib/features/home_widget/domain/widget_snapshot.dart).
 * Keep the field names in sync. Display strings arrive ready to show (Arabic,
 * Arabic-Indic digits), so this side never formats numbers.
 */
data class WidgetPrayer(
    val id: String,
    val label: String,
    val time: String,
    val at: Long,
    val done: Boolean,
)

data class WidgetFrame(
    val date: String,
    val from: Long,
    val until: Long,
    val title: String,
    val doneLabel: String,
    val allDone: Boolean,
    val quranLabel: String,
    val gymLabel: String,
    val prayers: List<WidgetPrayer>,
) {
    /** The prayer whose time has come and that isn't logged yet: the latest passed one. */
    fun duePrayer(now: Long): WidgetPrayer? = prayers.lastOrNull { it.at <= now }?.takeIf { !it.done }
}

class WidgetModel(val signedIn: Boolean, private val frames: List<WidgetFrame>) {

    /** The frame that contains [now], or null when the data is too old. */
    fun current(now: Long): WidgetFrame? = frames.firstOrNull { now >= it.from && now < it.until }

    /** The first prayer after [now], looking into the next days if needed. */
    fun nextPrayer(now: Long): WidgetPrayer? =
        frames.asSequence().filter { it.until > now }.flatMap { it.prayers.asSequence() }
            .firstOrNull { it.at > now }

    companion object {
        const val VERSION = 1

        /** Null for no data, another payload version, or anything malformed. */
        fun parse(raw: String?): WidgetModel? {
            if (raw.isNullOrEmpty()) return null
            return try {
                val json = JSONObject(raw)
                if (json.optInt("v") != VERSION) return null
                val frames = json.optJSONArray("frames")
                val parsed = (0 until (frames?.length() ?: 0)).map { frame(frames!!.getJSONObject(it)) }
                WidgetModel(json.optBoolean("signedIn"), parsed)
            } catch (e: JSONException) {
                null
            }
        }

        private fun frame(f: JSONObject): WidgetFrame {
            val prayers = f.getJSONArray("prayers")
            return WidgetFrame(
                date = f.getString("date"),
                from = f.getLong("from"),
                until = f.getLong("until"),
                title = f.optString("title"),
                doneLabel = f.optString("doneLabel"),
                allDone = f.optBoolean("allDone"),
                quranLabel = f.optString("quranLabel"),
                gymLabel = f.optString("gymLabel"),
                prayers = (0 until prayers.length()).map {
                    val p = prayers.getJSONObject(it)
                    WidgetPrayer(
                        id = p.getString("id"),
                        label = p.getString("label"),
                        time = p.getString("time"),
                        at = p.getLong("at"),
                        done = p.optBoolean("done"),
                    )
                },
            )
        }
    }
}
