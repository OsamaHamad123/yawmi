package com.osamahamad.yawmi.widget

import android.app.ActivityOptions
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import com.osamahamad.yawmi.MainActivity
import es.antonborri.home_widget.HomeWidgetBackgroundIntent

/** What a tap on the widget does. */
object DaabWidgetIntents {

    // App deep links (lib/core/router/deep_links.dart).
    const val TODAY = "daab://today"
    const val EXPENSE = "daab://log/expense"
    const val QURAN = "daab://log/quran"
    const val GYM = "daab://log/gym"
    fun prayerLink(id: String) = "daab://log/prayer?name=$id"

    /**
     * Opens the app on a `daab://` link: an ACTION_VIEW intent like the
     * launcher shortcuts (res/xml/shortcuts.xml), which Flutter hands to
     * go_router. singleTop: a running app gets it via onNewIntent.
     */
    @Suppress("DEPRECATION") // MODE_BACKGROUND_ACTIVITY_START_ALLOWED on API 36+
    fun open(context: Context, link: String): PendingIntent {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(link), context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        // Distinct request codes per link (the data already makes the intents
        // distinct; this just keeps them apart in dumpsys).
        val code = link.hashCode()
        if (Build.VERSION.SDK_INT < 34) {
            return PendingIntent.getActivity(context, code, intent, flags)
        }
        // Android 14+: allow this PendingIntent to start the activity from the
        // home screen (same as home_widget's own launch intent).
        val options = ActivityOptions.makeBasic()
        if (Build.VERSION.SDK_INT >= 35) {
            options.setPendingIntentCreatorBackgroundActivityStartMode(
                ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED,
            )
        } else {
            options.setPendingIntentBackgroundActivityStartMode(
                ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED,
            )
        }
        return PendingIntent.getActivity(context, code, intent, flags, options.toBundle())
    }

    /**
     * Logs a prayer without opening the app: home_widget runs the Dart
     * callback `onHomeWidgetAction` (lib/features/home_widget/background/)
     * with this URI. Format parsed by WidgetActions.parsePrayer.
     */
    fun markPrayer(context: Context, date: String, prayerId: String): PendingIntent =
        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("daabwidget://prayer?date=$date&name=$prayerId"),
        )

    /**
     * +1 Quran page on [date] without opening the app, same background
     * path as [markPrayer]. Parsed by WidgetActions.parse (host `quran`).
     */
    fun addQuranPage(context: Context, date: String): PendingIntent =
        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("daabwidget://quran?date=$date"),
        )

    /**
     * Gym done on [date] without opening the app (sets, never clears),
     * same background path as [markPrayer]. Host `gym` in WidgetActions.
     */
    fun markGym(context: Context, date: String): PendingIntent =
        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("daabwidget://gym?date=$date"),
        )
}
