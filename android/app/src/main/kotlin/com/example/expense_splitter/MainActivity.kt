package com.example.expense_splitter

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.expense_splitter/widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getWidgetData" -> {
                    val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                    val hasPending = prefs.getBoolean("flutter.widget_has_pending_expense", false)
                    
                    if (hasPending) {
                        val data = mapOf(
                            "title" to prefs.getString("flutter.widget_expense_title", ""),
                            "amount" to prefs.getString("flutter.widget_expense_amount", "0"),
                            "people" to prefs.getString("flutter.widget_expense_people", "1"),
                            "perPerson" to prefs.getString("flutter.widget_expense_per_person", "0"),
                            "timestamp" to prefs.getLong("flutter.widget_expense_timestamp", 0)
                        )
                        
                        // Clear the pending flag
                        prefs.edit().putBoolean("flutter.widget_has_pending_expense", false).apply()
                        
                        result.success(data)
                    } else {
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent?.action == "SAVE_WIDGET_EXPENSE" || intent?.getBooleanExtra("from_widget", false) == true) {
            // Widget data will be picked up by Flutter through the MethodChannel
        }
    }
}
