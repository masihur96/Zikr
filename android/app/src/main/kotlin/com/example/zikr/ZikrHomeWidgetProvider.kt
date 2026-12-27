package com.example.zikr

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

class ZikrHomeWidgetProvider : AppWidgetProvider() {
    companion object {
        const val ACTION_WIDGET_INCREMENT = "com.example.zikr.ACTION_WIDGET_INCREMENT"
        private const val PREFS_NAME = "zikr_home_widget_prefs"
        private const val KEY_ACTIVE_ZIKR_KEY = "activeZikrKey"
        private const val KEY_ACTIVE_COMBO_KEY = "activeComboKey"
        private const val KEY_ACTIVE_TITLE = "activeTitle"
        private const val KEY_ACTIVE_COUNT = "activeCount"
        private const val KEY_ACTIVE_TARGET = "activeTarget"
        private const val KEY_TODAY_TOTAL = "todayTotal"
        private const val KEY_TODAY_DATE = "todayDateKey"
        private const val KEY_STREAK_DAYS = "streakDays"
        private const val KEY_STREAK_IF_ZERO = "streakIfTodayZero"
        private const val KEY_IS_DARK = "isDarkMode"
        private const val KEY_IS_OLED = "isOledMode"
        private const val KEY_BN_DIGITS = "useBengaliDigits"
        private const val KEY_IS_ENGLISH = "isEnglish"
        private const val KEY_PENDING_DELTAS = "pendingDeltas"

        private val lock = Any()
        private val bnDigits = charArrayOf('০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯')

        private fun dateKeyFor(calendar: Calendar): String {
            val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            return fmt.format(calendar.time)
        }

        private fun todayDateKey(): String = dateKeyFor(Calendar.getInstance())

        private fun yesterdayDateKey(): String {
            val cal = Calendar.getInstance()
            cal.add(Calendar.DAY_OF_YEAR, -1)
            return dateKeyFor(cal)
        }

        private fun localizeDigits(input: String, useBengali: Boolean): String {
            if (!useBengali) return input
            val sb = StringBuilder(input.length)
            for (ch in input) {
                if (ch in '0'..'9') {
                    sb.append(bnDigits[ch - '0'])
                } else {
                    sb.append(ch)
                }
            }
            return sb.toString()
        }

        private fun pendingFlags(): Int {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
        }

        fun saveSnapshotFromFlutter(context: Context, args: Map<*, *>) {
            synchronized(lock) {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val editor = prefs.edit()
                editor.putString(
                    KEY_ACTIVE_ZIKR_KEY,
                    (args["activeZikrKey"] as? String)?.takeIf { it.isNotBlank() } ?: "subhanallah",
                )
                val comboKey = args["activeComboKey"] as? String
                if (comboKey.isNullOrBlank()) {
                    editor.remove(KEY_ACTIVE_COMBO_KEY)
                } else {
                    editor.putString(KEY_ACTIVE_COMBO_KEY, comboKey)
                }
                editor.putString(
                    KEY_ACTIVE_TITLE,
                    (args["activeTitle"] as? String)?.takeIf { it.isNotBlank() } ?: "সুবহানাল্লাহ",
                )
                editor.putInt(KEY_ACTIVE_COUNT, (args["activeCount"] as? Number)?.toInt() ?: 0)
                editor.putInt(KEY_ACTIVE_TARGET, (args["activeTarget"] as? Number)?.toInt() ?: 33)
                editor.putInt(KEY_TODAY_TOTAL, (args["todayTotal"] as? Number)?.toInt() ?: 0)
                editor.putString(
                    KEY_TODAY_DATE,
                    (args["todayDateKey"] as? String)?.takeIf { it.isNotBlank() } ?: todayDateKey(),
                )
                editor.putInt(KEY_STREAK_DAYS, (args["streakDays"] as? Number)?.toInt() ?: 0)
                editor.putInt(
                    KEY_STREAK_IF_ZERO,
                    (args["streakIfTodayZero"] as? Number)?.toInt() ?: 0,
                )
                editor.putBoolean(KEY_IS_DARK, (args["isDarkMode"] as? Boolean) ?: false)
                editor.putBoolean(KEY_IS_OLED, (args["isOledMode"] as? Boolean) ?: false)
                editor.putBoolean(KEY_BN_DIGITS, (args["useBengaliDigits"] as? Boolean) ?: true)
                editor.putBoolean(KEY_IS_ENGLISH, (args["isEnglish"] as? Boolean) ?: false)
                editor.commit()
            }
            updateAllWidgets(context)
        }

        fun consumePendingIncrements(context: Context): List<Map<String, Any?>> {
            val out = mutableListOf<Map<String, Any?>>()
            synchronized(lock) {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val raw = prefs.getString(KEY_PENDING_DELTAS, null) ?: return out
                val array = try {
                    JSONArray(raw)
                } catch (_: Exception) {
                    JSONArray()
                }
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val delta = obj.optInt("delta", 0)
                    val dateKey = obj.optString("dateKey", "")
                    val zikrKey = obj.optString("zikrKey", "")
                    val comboKey = obj.optString("comboKey", "").takeIf { it.isNotBlank() }
                    if (delta > 0 && dateKey.isNotBlank() && zikrKey.isNotBlank()) {
                        out.add(
                            mapOf(
                                "dateKey" to dateKey,
                                "delta" to delta,
                                "zikrKey" to zikrKey,
                                "comboKey" to comboKey,
                            ),
                        )
                    }
                }
                prefs.edit().remove(KEY_PENDING_DELTAS).commit()
            }
            return out
        }

        fun hasPendingIncrements(context: Context): Boolean {
            synchronized(lock) {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val raw = prefs.getString(KEY_PENDING_DELTAS, null) ?: return false
                return try {
                    JSONArray(raw).length() > 0
                } catch (_: Exception) {
                    false
                }
            }
        }

        fun handleIncrementFromWidget(context: Context) {
            synchronized(lock) {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val nowDateKey = todayDateKey()
                val yesterdayKey = yesterdayDateKey()
                val storedDateKey = prefs.getString(KEY_TODAY_DATE, "") ?: ""
                val activeZikrKey = prefs.getString(KEY_ACTIVE_ZIKR_KEY, "subhanallah") ?: "subhanallah"
                val activeComboKey = prefs.getString(KEY_ACTIVE_COMBO_KEY, null)?.takeIf { it.isNotBlank() }
                var activeCount = prefs.getInt(KEY_ACTIVE_COUNT, 0)
                var todayTotal = prefs.getInt(KEY_TODAY_TOTAL, 0)
                var streakDays = prefs.getInt(KEY_STREAK_DAYS, 0)
                var streakIfZero = prefs.getInt(KEY_STREAK_IF_ZERO, 0)

                if (storedDateKey.isNotEmpty() && storedDateKey != nowDateKey) {
                    streakIfZero = if (storedDateKey == yesterdayKey && todayTotal > 0) {
                        streakDays
                    } else {
                        0
                    }
                    todayTotal = 0
                }

                todayTotal += 1
                activeCount += 1
                streakDays = streakIfZero + 1

                val existingRaw = prefs.getString(KEY_PENDING_DELTAS, null)
                val array = try {
                    if (existingRaw.isNullOrBlank()) JSONArray() else JSONArray(existingRaw)
                } catch (_: Exception) {
                    JSONArray()
                }
                var merged = false
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val sameDate = obj.optString("dateKey") == nowDateKey
                    val sameZikr = obj.optString("zikrKey") == activeZikrKey
                    val existingCombo = obj.optString("comboKey", "").takeIf { it.isNotBlank() }
                    if (sameDate && sameZikr && existingCombo == activeComboKey) {
                        obj.put("delta", obj.optInt("delta", 0) + 1)
                        merged = true
                        break
                    }
                }
                if (!merged) {
                    val entry = JSONObject().apply {
                        put("dateKey", nowDateKey)
                        put("delta", 1)
                        put("zikrKey", activeZikrKey)
                        if (activeComboKey != null) {
                            put("comboKey", activeComboKey)
                        }
                    }
                    array.put(entry)
                }

                prefs.edit()
                    .putString(KEY_TODAY_DATE, nowDateKey)
                    .putInt(KEY_TODAY_TOTAL, todayTotal)
                    .putInt(KEY_ACTIVE_COUNT, activeCount)
                    .putInt(KEY_STREAK_DAYS, streakDays)
                    .putInt(KEY_STREAK_IF_ZERO, streakIfZero)
                    .putString(KEY_PENDING_DELTAS, array.toString())
                    .commit()
            }
            updateAllWidgets(context)
            MainActivity.notifyWidgetUpdated()
        }

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, ZikrHomeWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return
            for (appWidgetId in ids) {
                updateAppWidget(context, manager, appWidgetId)
            }
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val isEnglish = prefs.getBoolean(KEY_IS_ENGLISH, false)
            val useBnDigits = prefs.getBoolean(KEY_BN_DIGITS, true)
            val isDark = prefs.getBoolean(KEY_IS_DARK, false)
            val isOled = prefs.getBoolean(KEY_IS_OLED, false)

            val defaultTitle = if (isEnglish) "SubhanAllah" else "সুবহানাল্লাহ"
            val activeTitle = prefs.getString(KEY_ACTIVE_TITLE, defaultTitle) ?: defaultTitle
            val activeCount = prefs.getInt(KEY_ACTIVE_COUNT, 0)
            val activeTarget = prefs.getInt(KEY_ACTIVE_TARGET, 33).coerceAtLeast(1)

            val nowDateKey = todayDateKey()
            val yesterdayKey = yesterdayDateKey()
            val storedDateKey = prefs.getString(KEY_TODAY_DATE, "") ?: ""
            var todayTotal = prefs.getInt(KEY_TODAY_TOTAL, 0)
            var streakDays = prefs.getInt(KEY_STREAK_DAYS, 0)
            if (storedDateKey.isNotEmpty() && storedDateKey != nowDateKey) {
                streakDays = if (storedDateKey == yesterdayKey && todayTotal > 0) {
                    streakDays
                } else {
                    0
                }
                todayTotal = 0
            }

            val todayStr = localizeDigits(todayTotal.toString(), useBnDigits)
            val streakStr = localizeDigits(streakDays.toString(), useBnDigits)
            val countStr = localizeDigits(activeCount.toString(), useBnDigits)
            val targetStr = localizeDigits(activeTarget.toString(), useBnDigits)
            val plusOneStr = "+${localizeDigits("1", useBnDigits)}"

            val todayText = if (isEnglish) "Today: $todayStr" else "আজকে: $todayStr"
            val streakText = if (isEnglish) "Streak: ${streakStr}d" else "স্ট্রিক: $streakStr দিন"
            val progressText = "$countStr / $targetStr"

            val views = RemoteViews(context.packageName, R.layout.zikr_home_widget)
            views.setTextViewText(R.id.widget_today, todayText)
            views.setTextViewText(R.id.widget_streak, streakText)
            views.setTextViewText(R.id.widget_title, activeTitle)
            views.setTextViewText(R.id.widget_progress, progressText)
            views.setTextViewText(R.id.widget_increment_btn, plusOneStr)

            val bgRes = when {
                isOled -> R.drawable.widget_bg_oled
                isDark -> R.drawable.widget_bg_dark
                else -> R.drawable.widget_bg_light
            }
            val btnRes = when {
                isOled -> R.drawable.widget_btn_oled
                isDark -> R.drawable.widget_btn_dark
                else -> R.drawable.widget_btn_light
            }
            val primaryTextColor = if (isDark || isOled) Color.parseColor("#F5F5F5") else Color.parseColor("#111111")
            val mutedTextColor = if (isDark || isOled) Color.parseColor("#A8A8A8") else Color.parseColor("#666666")
            val dotTextColor = if (isDark || isOled) Color.parseColor("#666666") else Color.parseColor("#999999")
            val btnTextColor = if (isDark || isOled) Color.parseColor("#111111") else Color.parseColor("#FFFFFF")

            views.setInt(R.id.widget_root, "setBackgroundResource", bgRes)
            views.setInt(R.id.widget_increment_btn, "setBackgroundResource", btnRes)
            views.setTextColor(R.id.widget_title, primaryTextColor)
            views.setTextColor(R.id.widget_progress, mutedTextColor)
            views.setTextColor(R.id.widget_today, mutedTextColor)
            views.setTextColor(R.id.widget_streak, mutedTextColor)
            views.setTextColor(R.id.widget_dot, dotTextColor)
            views.setTextColor(R.id.widget_increment_btn, btnTextColor)

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val openPendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId * 2,
                openIntent,
                pendingFlags(),
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPendingIntent)

            val incIntent = Intent(context, ZikrHomeWidgetProvider::class.java).apply {
                action = ACTION_WIDGET_INCREMENT
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            }
            val incPendingIntent = PendingIntent.getBroadcast(
                context,
                appWidgetId * 2 + 1,
                incIntent,
                pendingFlags(),
            )
            views.setOnClickPendingIntent(R.id.widget_increment_btn, incPendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_WIDGET_INCREMENT) {
            handleIncrementFromWidget(context)
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }
}
