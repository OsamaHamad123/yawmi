package com.osamahamad.yawmi.widget

import android.content.Context
import android.view.View
import android.widget.RemoteViews
import com.osamahamad.yawmi.R

/**
 * The three widget sizes (UX 03 §6). Class names are referenced from
 * AndroidManifest.xml and from the Dart side (HomeWidgetGateway.providers),
 * so renaming one means updating both.
 */

/** Small 2x1: the due (or next) prayer + a round "صلّيت ✓" button. */
class DaabSmallWidget : DaabWidgetProvider() {
    override fun render(context: Context, model: WidgetModel, frame: WidgetFrame, now: Long): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.daab_widget_small)
        views.setOnClickPendingIntent(R.id.daab_widget_root, DaabWidgetIntents.open(context, DaabWidgetIntents.TODAY))
        val due = frame.duePrayer(now)
        val next = model.nextPrayer(now)
        when {
            due != null -> {
                views.setTextViewText(R.id.daab_small_caption, context.getString(R.string.daab_widget_now))
                views.setTextViewText(R.id.daab_small_main, "${due.label} ${due.time}")
                views.setViewVisibility(R.id.daab_small_check, View.VISIBLE)
                views.setOnClickPendingIntent(
                    R.id.daab_small_check,
                    DaabWidgetIntents.markPrayer(context, frame.date, due.id),
                )
                views.setContentDescription(
                    R.id.daab_small_check,
                    context.getString(R.string.daab_widget_a11y_log_prayer, due.label),
                )
            }
            else -> {
                // Nothing to log now: all done ("٥/٥ ✓") or waiting for the next one.
                val caption = if (frame.allDone) frame.doneLabel else context.getString(R.string.daab_widget_next)
                views.setTextViewText(R.id.daab_small_caption, caption)
                views.setTextViewText(R.id.daab_small_main, next?.let { "${it.label} ${it.time}" } ?: frame.doneLabel)
                views.setViewVisibility(R.id.daab_small_check, View.GONE)
            }
        }
        return views
    }
}

/** Medium 4x1: the five prayers + "مصروف". */
class DaabMediumWidget : DaabWidgetProvider() {
    override fun render(context: Context, model: WidgetModel, frame: WidgetFrame, now: Long): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.daab_widget_medium)
        views.setOnClickPendingIntent(R.id.daab_widget_root, DaabWidgetIntents.open(context, DaabWidgetIntents.TODAY))
        DaabPrayerRow.fill(context, views, frame, now, showTimes = false)
        views.setOnClickPendingIntent(
            R.id.daab_expense_button,
            DaabWidgetIntents.open(context, DaabWidgetIntents.EXPENSE),
        )
        return views
    }
}

/** Large 4x2: header, the five prayers with times, +١ صفحة / جيم / مصروف. */
class DaabLargeWidget : DaabWidgetProvider() {
    override fun render(context: Context, model: WidgetModel, frame: WidgetFrame, now: Long): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.daab_widget_large)
        views.setTextViewText(R.id.daab_large_title, frame.title)
        val next = model.nextPrayer(now)
        val nextText = if (frame.allDone || next == null) {
            frame.doneLabel
        } else {
            "${context.getString(R.string.daab_widget_next)}: ${next.label} ${next.time}"
        }
        views.setTextViewText(R.id.daab_large_next, nextText)
        views.setOnClickPendingIntent(R.id.daab_widget_root, DaabWidgetIntents.open(context, DaabWidgetIntents.TODAY))
        DaabPrayerRow.fill(context, views, frame, now, showTimes = true)
        views.setTextViewText(R.id.daab_quran_label, frame.quranLabel)
        views.setContentDescription(R.id.daab_quran_button, frame.quranLabel)
        views.setTextViewText(R.id.daab_gym_label, frame.gymLabel)
        views.setContentDescription(R.id.daab_gym_button, frame.gymLabel)
        // Logged in the background like the prayer buttons (no app launch);
        // the Dart side redraws the label ("+١ صفحة · ٤", "جيم ✓").
        views.setOnClickPendingIntent(R.id.daab_quran_button, DaabWidgetIntents.addQuranPage(context, frame.date))
        views.setOnClickPendingIntent(R.id.daab_gym_button, DaabWidgetIntents.markGym(context, frame.date))
        views.setOnClickPendingIntent(R.id.daab_expense_button, DaabWidgetIntents.open(context, DaabWidgetIntents.EXPENSE))
        return views
    }
}
