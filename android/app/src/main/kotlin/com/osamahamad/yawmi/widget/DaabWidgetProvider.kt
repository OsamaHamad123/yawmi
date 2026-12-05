package com.osamahamad.yawmi.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import com.osamahamad.yawmi.R
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Shared base of the three widget sizes. Reads the JSON payload the app
 * writes (HomeWidgetGateway.payloadKey), picks the frame for "now" and lets
 * the size render it. Rendering happens on every app write, at each prayer
 * time / new day (scheduled by the app), and every 30 min as a safety net.
 */
abstract class DaabWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val model = WidgetModel.parse(widgetData.getString(PAYLOAD_KEY, null))
        val now = System.currentTimeMillis()
        val frame = model?.current(now)
        val views = when {
            model == null || !model.signedIn -> message(context, R.string.daab_widget_signed_out)
            frame == null -> message(context, R.string.daab_widget_stale)
            else -> render(context, model, frame, now)
        }
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    protected abstract fun render(
        context: Context,
        model: WidgetModel,
        frame: WidgetFrame,
        now: Long,
    ): RemoteViews

    private fun message(context: Context, text: Int): RemoteViews =
        RemoteViews(context.packageName, R.layout.daab_widget_message).apply {
            setTextViewText(R.id.daab_message, context.getString(text))
            setOnClickPendingIntent(R.id.daab_widget_root, DaabWidgetIntents.open(context, DaabWidgetIntents.TODAY))
        }

    companion object {
        /** Same key as HomeWidgetGateway.payloadKey (Dart). */
        const val PAYLOAD_KEY = "daab.widget.payload"
    }
}

/** The five prayer cells of the medium and large widgets. */
internal object DaabPrayerRow {

    fun fill(
        context: Context,
        views: RemoteViews,
        frame: WidgetFrame,
        now: Long,
        showTimes: Boolean,
    ) {
        views.removeAllViews(R.id.daab_prayer_row)
        val due = frame.duePrayer(now)
        for (p in frame.prayers) {
            val cell = RemoteViews(context.packageName, R.layout.daab_widget_prayer_item)
            cell.setTextViewText(R.id.daab_prayer_label, p.label)
            if (showTimes) {
                cell.setTextViewText(R.id.daab_prayer_time, p.time)
                cell.setViewVisibility(R.id.daab_prayer_time, View.VISIBLE)
            }
            val background = when {
                p.done -> R.drawable.daab_widget_dot_done
                p == due -> R.drawable.daab_widget_dot_due
                else -> R.drawable.daab_widget_dot_todo
            }
            cell.setInt(R.id.daab_prayer_dot, "setBackgroundResource", background)
            cell.setImageViewResource(R.id.daab_prayer_dot, if (p.done) R.drawable.ic_daab_widget_check else 0)

            // Passed and not logged → log in the background (no app).
            // Logged → open Today. Upcoming → let the app decide (sheet).
            val (intent, description) = when {
                p.done -> DaabWidgetIntents.open(context, DaabWidgetIntents.TODAY) to
                    context.getString(R.string.daab_widget_a11y_prayer_done, p.label)
                p.at <= now -> DaabWidgetIntents.markPrayer(context, frame.date, p.id) to
                    context.getString(R.string.daab_widget_a11y_log_prayer, p.label)
                else -> DaabWidgetIntents.open(context, DaabWidgetIntents.prayerLink(p.id)) to
                    context.getString(R.string.daab_widget_a11y_prayer_upcoming, p.label, p.time)
            }
            cell.setOnClickPendingIntent(R.id.daab_prayer_item, intent)
            cell.setContentDescription(R.id.daab_prayer_item, description)
            views.addView(R.id.daab_prayer_row, cell)
        }
    }
}
