package com.zonocapensis.formlab

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Native Android home screen AppWidgetProvider for FormLab.
 *
 * Reads synced training state from `home_widget`'s SharedPreferences and opens
 * FormLab directly on the Workout tab via `formlab://workout`.
 */
class FormLabHomeWidgetProvider : HomeWidgetProvider() {

    companion object {
        private const val KEY_TITLE = "formlab_widget_title"
        private const val KEY_MESOCYCLE = "formlab_widget_mesocycle"
        private const val KEY_WEEKLY_PROGRESS = "formlab_widget_weekly_progress"
        private const val KEY_STREAK = "formlab_widget_streak"
        private const val KEY_STATUS = "formlab_widget_status"
        private const val KEY_CTA = "formlab_widget_cta"
        private const val WORKOUT_LAUNCH_URI = "formlab://workout"
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val defaultTitle = context.getString(R.string.formlab_widget_default_title)
        val defaultStatus = context.getString(R.string.formlab_widget_default_status)
        val defaultCta = context.getString(R.string.formlab_widget_default_cta)

        val title = widgetData.getString(KEY_TITLE, null)?.takeIf { it.isNotBlank() }
            ?: defaultTitle
        val mesocycle = widgetData.getString(KEY_MESOCYCLE, null)?.trim().orEmpty()
        val weeklyProgress = widgetData.getString(KEY_WEEKLY_PROGRESS, null)
            ?.takeIf { it.isNotBlank() } ?: "0 / 3"
        val streak = widgetData.getString(KEY_STREAK, null)
            ?.takeIf { it.isNotBlank() } ?: "0d"
        val status = widgetData.getString(KEY_STATUS, null)?.takeIf { it.isNotBlank() }
            ?: defaultStatus
        val cta = widgetData.getString(KEY_CTA, null)?.takeIf { it.isNotBlank() }
            ?: defaultCta

        val launchPendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(WORKOUT_LAUNCH_URI),
        )

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.formlab_home_widget).apply {
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_status, status)
                setTextViewText(R.id.widget_weekly_progress, weeklyProgress)
                setTextViewText(R.id.widget_streak, streak)
                setTextViewText(R.id.widget_cta_button, cta)

                if (mesocycle.isNotEmpty()) {
                    setTextViewText(R.id.widget_mesocycle, mesocycle)
                    setViewVisibility(R.id.widget_mesocycle, View.VISIBLE)
                } else {
                    setViewVisibility(R.id.widget_mesocycle, View.GONE)
                }

                setOnClickPendingIntent(R.id.widget_root, launchPendingIntent)
                setOnClickPendingIntent(R.id.widget_cta_button, launchPendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
