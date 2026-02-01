package com.example.expense_splitter

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

class ExpenseWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(
                context.packageName,
                R.layout.expense_widget
            ).apply {
                // Set click listener to show dialog
                val intent = Intent(context, QuickExpenseActivity::class.java)
                val pendingIntent = PendingIntent.getActivity(
                    context,
                    0,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                setOnClickPendingIntent(R.id.widget_add_button, pendingIntent)
                setOnClickPendingIntent(android.R.id.background, pendingIntent)

                // Update text from shared preferences
                val widgetData = HomeWidgetPlugin.getData(context)
                val title = widgetData.getString("widget_title", "Quick Expense")
                val message = widgetData.getString("widget_message", "Tap to add expense")
                
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_message, message)
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
