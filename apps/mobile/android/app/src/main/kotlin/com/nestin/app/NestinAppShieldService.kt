package com.nestin.app

import android.accessibilityservice.AccessibilityService
import android.app.AppOpsManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

/**
 * Play-policy transparent AccessibilityService for Shared Device Integration
 * (enforcing both Roo Digital Discipline policies, real-time external Usage Limit rules,
 * and Seren's Break the Cycle — Mindful App Pause).
 *
 * Strictly listens only to foreground window transitions (`TYPE_WINDOW_STATE_CHANGED`)
 * with `canRetrieveWindowContent="false"` — never inspects screen text, passwords,
 * URLs, or keystrokes. Always preserves emergency calling, dialers, system UI, and Nestin.
 */
class NestinAppShieldService : AccessibilityService() {

    companion object {
        const val PREFS_NAME = "nestin_restriction_policy"
        const val KEY_POLICIES_JSON = "policies_json"
        const val KEY_USAGE_LIMIT_RULES_JSON = "usage_limit_rules_json"
        const val KEY_FOCUS_EXPIRES_AT_MS = "focus_expires_at_ms"
        const val KEY_GRACE_PREFIX = "grace_"
        const val KEY_WARN_DEBOUNCE_PREFIX = "usage_warn_"
        const val REMINDER_GRACE_MS = 5 * 60 * 1000L

        const val KEY_BTC_MINDFUL_PAUSE_JSON = "btc_mindful_pause_json"
        const val KEY_BTC_GRACE_PREFIX = "btc_grace_"
        const val KEY_BTC_SNOOZED_UNTIL_MS = "btc_snoozed_until_ms"
        const val KEY_BTC_STEP_BACK_COUNT = "btc_step_back_count"

        private const val SHIELD_NOTIF_CHANNEL_ID = "nestin_app_shield_alert_channel"
        private const val WELLBEING_NOTIF_CHANNEL_ID = "nestin_wellbeing_channel"
        private const val SHIELD_NOTIF_ID = 9410
        private const val USAGE_WARN_BASE_ID = 9600

        @Volatile
        private var lastHandledPackage: String? = null

        @Volatile
        private var lastHandledAtMs: Long = 0L

        private val ESSENTIAL_PACKAGES = setOf(
            "com.android.dialer",
            "com.google.android.dialer",
            "com.samsung.android.dialer",
            "com.android.server.telecom",
            "com.android.phone",
            "com.android.emergency",
            "com.android.incallui",
            "com.android.settings",
            "com.android.systemui",
            "com.android.permissioncontroller",
            "com.google.android.permissioncontroller"
        )

        fun isEssentialPackage(pkg: String, hostPkg: String): Boolean {
            val lower = pkg.lowercase()
            if (lower.isBlank()) return true
            if (lower == hostPkg.lowercase()) return true
            if (ESSENTIAL_PACKAGES.contains(lower)) return true
            if (lower.contains("emergency") || lower.contains("telecom") || lower.endsWith(".dialer")) {
                return true
            }
            if (lower.contains("inputmethod") || lower.endsWith("launcher") || lower.contains(".launcher")) {
                return true
            }
            return false
        }

        /**
         * Shared real-time interceptor invoked by both [NestinAppShieldService] (Accessibility)
         * and [DeviceControlPlugin]'s background UsageStats foreground watcher.
         */
        fun interceptPackageIfNeeded(
            context: Context,
            pkg: String,
            fromAccessibility: Boolean = false
        ): Boolean {
            val appCtx = context.applicationContext
            if (isEssentialPackage(pkg, appCtx.packageName)) return false

            val now = System.currentTimeMillis()
            if (pkg == lastHandledPackage && (now - lastHandledAtMs) < 1200L) {
                return false
            }

            val prefs = appCtx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val matched = findActiveInterventionForPackage(appCtx, prefs, pkg, now) ?: return false

            lastHandledPackage = pkg
            lastHandledAtMs = now

            val canContinue = matched.optBoolean("canContinue", true)
            val appName = matched.optString("appName", pkg)
            val interventionKind = matched.optString("interventionKind", "roo_discipline")
            val sourceLabel = matched.optString("sourceLabel", "Digital Discipline")
            val title = matched.optString("title", "Focus Guard Active")
            val reason = matched.optString("reason", "Mindful pause is active for this app.")
            val motivation = matched.optString("motivation", "")
            val pauseSeconds = matched.optInt("pauseDurationSeconds", 0)
            val graceMinutes = matched.optInt("cooldownGraceMinutes", 5)
            val hasAppFast = matched.optBoolean("hasActiveAppFast", false) ||
                sourceLabel.contains("App Fast", ignoreCase = true)

            val intent = Intent(appCtx, NestinShieldActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
                putExtra(NestinShieldActivity.EXTRA_PACKAGE_NAME, pkg)
                putExtra(NestinShieldActivity.EXTRA_APP_NAME, appName)
                putExtra(NestinShieldActivity.EXTRA_INTERVENTION_KIND, interventionKind)
                putExtra(NestinShieldActivity.EXTRA_SOURCE_LABEL, sourceLabel)
                putExtra(NestinShieldActivity.EXTRA_TITLE, title)
                putExtra(NestinShieldActivity.EXTRA_REASON, reason)
                putExtra(NestinShieldActivity.EXTRA_MOTIVATION, motivation)
                putExtra(NestinShieldActivity.EXTRA_CAN_CONTINUE, canContinue)
                putExtra(NestinShieldActivity.EXTRA_PAUSE_SECONDS, pauseSeconds)
                putExtra(NestinShieldActivity.EXTRA_GRACE_MINUTES, graceMinutes)
                putExtra(NestinShieldActivity.EXTRA_HAS_APP_FAST, hasAppFast)
            }

            try {
                appCtx.startActivity(intent)
            } catch (_: Exception) {
                // Handled by full-screen notification fallback below
            }

            val canDrawOverlays = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Settings.canDrawOverlays(appCtx)
            } else {
                true
            }
            if (!fromAccessibility && !canDrawOverlays) {
                postHeadsUpShieldNotification(appCtx, intent, appName, title, reason, motivation)
            }
            return true
        }

        private fun findActiveInterventionForPackage(
            context: Context,
            prefs: android.content.SharedPreferences,
            pkg: String,
            nowMs: Long
        ): JSONObject? {
            val rooRaw = prefs.getString(KEY_POLICIES_JSON, null)
            val rooMatch = if (!rooRaw.isNullOrBlank()) {
                findActiveRooPolicy(rooRaw, prefs, pkg, nowMs)
            } else {
                null
            }

            // Evaluate live external usage-limit rules directly via UsageStatsManager
            val usageRaw = prefs.getString(KEY_USAGE_LIMIT_RULES_JSON, null)
            val liveUsageMatch = if (!usageRaw.isNullOrBlank()) {
                evaluateLiveUsageRuleForPackage(context, usageRaw, prefs, pkg, nowMs)
            } else {
                null
            }

            // Strict non-bypassable policy from either Roo policy or live Usage Limit takes top precedence
            if (rooMatch != null && !rooMatch.optBoolean("canContinue", true)) {
                return rooMatch
            }
            if (liveUsageMatch != null && !liveUsageMatch.optBoolean("canContinue", true)) {
                return liveUsageMatch
            }

            val btcRaw = prefs.getString(KEY_BTC_MINDFUL_PAUSE_JSON, null)
            val btcMatch = if (!btcRaw.isNullOrBlank()) {
                findActiveBtcMindfulPause(context, btcRaw, prefs, pkg, nowMs)
            } else {
                null
            }

            if (btcMatch != null) {
                return btcMatch
            }
            if (rooMatch != null) {
                return rooMatch
            }
            return liveUsageMatch
        }

        private fun evaluateLiveUsageRuleForPackage(
            context: Context,
            rawJson: String,
            prefs: android.content.SharedPreferences,
            pkg: String,
            nowMs: Long
        ): JSONObject? {
            return try {
                val arr = JSONArray(rawJson)
                var ruleObj: JSONObject? = null
                for (i in 0 until arr.length()) {
                    val item = arr.optJSONObject(i) ?: continue
                    if (!item.optBoolean("isEnabled", true)) continue
                    if (item.optString("packageName") == pkg) {
                        ruleObj = item
                        break
                    }
                }
                val rule = ruleObj ?: return null

                val appName = rule.optString("displayName").takeIf { it.isNotBlank() }
                    ?: resolvePackageLabel(context, pkg)
                val resetHour = rule.optInt("dailyResetHour", 0).coerceIn(0, 23)
                val resetMinute = rule.optInt("dailyResetMinute", 0).coerceIn(0, 59)
                val interventionLevel = rule.optString("interventionLevel", "preLimitWarning")
                val limitAction = rule.optString("limitAction", "warningOnly")

                val nowCal = Calendar.getInstance().apply { timeInMillis = nowMs }
                val dayOfWeek = nowCal.get(Calendar.DAY_OF_WEEK)
                val isWeekend = dayOfWeek == Calendar.SATURDAY || dayOfWeek == Calendar.SUNDAY
                val dailyDefault = rule.optInt("dailyLimitMinutes", 45).coerceAtLeast(1)
                val limitMinutes = if (isWeekend && !rule.isNull("weekendLimitMinutes")) {
                    rule.optInt("weekendLimitMinutes", dailyDefault).coerceAtLeast(1)
                } else if (!isWeekend && !rule.isNull("weekdayLimitMinutes")) {
                    rule.optInt("weekdayLimitMinutes", dailyDefault).coerceAtLeast(1)
                } else {
                    dailyDefault
                }
                val warningPct = rule.optInt("warningThresholdPercent", 80).coerceIn(10, 99)
                val warningMinutes = ((limitMinutes * warningPct) / 100.0).toInt().coerceAtLeast(1)

                val boundaryCal = Calendar.getInstance().apply {
                    timeInMillis = nowMs
                    set(Calendar.HOUR_OF_DAY, resetHour)
                    set(Calendar.MINUTE, resetMinute)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                    if (timeInMillis > nowMs) {
                        add(Calendar.DAY_OF_YEAR, -1)
                    }
                }
                val startMs = boundaryCal.timeInMillis
                val windowKey = String.format(
                    Locale.US,
                    "%04d-%02d-%02d@%02d:%02d",
                    boundaryCal.get(Calendar.YEAR),
                    boundaryCal.get(Calendar.MONTH) + 1,
                    boundaryCal.get(Calendar.DAY_OF_MONTH),
                    resetHour,
                    resetMinute
                )

                // Check overnight/blocked schedule window if configured
                val schedStart = rule.optString("blockedScheduleStart", "")
                val schedEnd = rule.optString("blockedScheduleEnd", "")
                val inBlockedSchedule = isWithinScheduleWindow(nowCal, schedStart, schedEnd) &&
                    (interventionLevel == "blockingSchedule" ||
                        interventionLevel == "strictModeGuard" ||
                        interventionLevel == "timedSoftPause")

                val usedMinutes = queryPackageForegroundMinutes(context, pkg, startMs, nowMs)

                if (usedMinutes >= limitMinutes) {
                    if (limitAction == "warningOnly" && interventionLevel != "trackOnly") {
                        postDebouncedUsageWarning(
                            context = context,
                            prefs = prefs,
                            pkg = pkg,
                            windowKey = windowKey,
                            tier = "limit_reached",
                            title = "$appName · Daily limit reached",
                            body = "Used ${usedMinutes}m of your ${limitMinutes}m daily allowance."
                        )
                        return null
                    }
                    if (limitAction == "reminderPause" || limitAction == "strictBlock") {
                        val canContinue = limitAction != "strictBlock"
                        if (canContinue) {
                            val graceUntil = prefs.getLong("$KEY_GRACE_PREFIX$pkg", 0L)
                            if (nowMs < graceUntil) {
                                return null
                            }
                        }
                        return JSONObject().apply {
                            put("packageName", pkg)
                            put("appName", appName)
                            put("interventionKind", "roo_discipline")
                            put("sourceLabel", "Daily Allowance")
                            put("title", "Daily limit reached · ${usedMinutes}m / ${limitMinutes}m")
                            put(
                                "reason",
                                "You have reached today's ${limitMinutes}m allowance for $appName."
                            )
                            put("motivation", "")
                            put("canContinue", canContinue)
                            put("pauseDurationSeconds", 0)
                            put("cooldownGraceMinutes", 5)
                            put("hasActiveAppFast", false)
                        }
                    }
                } else if (usedMinutes >= warningMinutes && interventionLevel != "trackOnly") {
                    postDebouncedUsageWarning(
                        context = context,
                        prefs = prefs,
                        pkg = pkg,
                        windowKey = windowKey,
                        tier = "pre_limit_$warningPct",
                        title = "$appName · ${limitMinutes - usedMinutes}m left today",
                        body = "Used ${usedMinutes}m of your ${limitMinutes}m daily allowance ($warningPct%)."
                    )
                }

                if (inBlockedSchedule) {
                    val strictSchedule = interventionLevel == "strictModeGuard" ||
                        interventionLevel == "blockingSchedule"
                    val canContinue = !strictSchedule
                    if (canContinue) {
                        val graceUntil = prefs.getLong("$KEY_GRACE_PREFIX$pkg", 0L)
                        if (nowMs < graceUntil) return null
                    }
                    return JSONObject().apply {
                        put("packageName", pkg)
                        put("appName", appName)
                        put("interventionKind", "roo_discipline")
                        put("sourceLabel", "Quiet Schedule")
                        put("title", "Scheduled quiet window · $schedStart–$schedEnd")
                        put("reason", "$appName is paused during your scheduled quiet hours.")
                        put("motivation", "")
                        put("canContinue", canContinue)
                        put("pauseDurationSeconds", 0)
                        put("cooldownGraceMinutes", 5)
                        put("hasActiveAppFast", false)
                    }
                }

                null
            } catch (_: Exception) {
                null
            }
        }

        private fun isWithinScheduleWindow(nowCal: Calendar, startStr: String, endStr: String): Boolean {
            if (startStr.isBlank() || endStr.isBlank()) return false
            val sParts = startStr.split(":")
            val eParts = endStr.split(":")
            if (sParts.size != 2 || eParts.size != 2) return false
            val sMin = (sParts[0].toIntOrNull() ?: return false) * 60 + (sParts[1].toIntOrNull() ?: return false)
            val eMin = (eParts[0].toIntOrNull() ?: return false) * 60 + (eParts[1].toIntOrNull() ?: return false)
            val nowMin = nowCal.get(Calendar.HOUR_OF_DAY) * 60 + nowCal.get(Calendar.MINUTE)
            return if (sMin <= eMin) {
                nowMin in sMin until eMin
            } else {
                nowMin >= sMin || nowMin < eMin
            }
        }

        private fun hasUsageAccess(context: Context): Boolean {
            return try {
                val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    appOps.unsafeCheckOpNoThrow(
                        AppOpsManager.OPSTR_GET_USAGE_STATS,
                        Process.myUid(),
                        context.packageName
                    )
                } else {
                    @Suppress("DEPRECATION")
                    appOps.checkOpNoThrow(
                        AppOpsManager.OPSTR_GET_USAGE_STATS,
                        Process.myUid(),
                        context.packageName
                    )
                }
                mode == AppOpsManager.MODE_ALLOWED
            } catch (_: Exception) {
                false
            }
        }

        private fun queryPackageForegroundMinutes(
            context: Context,
            pkg: String,
            startMs: Long,
            endMs: Long
        ): Int {
            if (!hasUsageAccess(context)) return 0
            return try {
                val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
                    ?: return 0
                val aggregated = usm.queryAndAggregateUsageStats(startMs, endMs) ?: return 0
                val stat = aggregated[pkg] ?: return 0
                (stat.totalTimeInForeground / 60_000L).toInt().coerceAtLeast(0)
            } catch (_: Exception) {
                0
            }
        }

        private fun postDebouncedUsageWarning(
            context: Context,
            prefs: android.content.SharedPreferences,
            pkg: String,
            windowKey: String,
            tier: String,
            title: String,
            body: String
        ) {
            val debounceKey = "${KEY_WARN_DEBOUNCE_PREFIX}${pkg}_${windowKey}_$tier"
            if (prefs.getBoolean(debounceKey, false)) return
            prefs.edit().putBoolean(debounceKey, true).apply()

            try {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val channel = NotificationChannel(
                        WELLBEING_NOTIF_CHANNEL_ID,
                        "Digital Discipline & Allowance Alerts",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Heads-up alerts when approaching or reaching daily app allowances"
                    }
                    nm.createNotificationChannel(channel)
                }
                val launchIntent = context.packageManager
                    .getLaunchIntentForPackage(context.packageName)
                    ?.apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    }
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                val pending = if (launchIntent != null) {
                    PendingIntent.getActivity(context, USAGE_WARN_BASE_ID, launchIntent, flags)
                } else {
                    null
                }
                val notif = NotificationCompat.Builder(context, WELLBEING_NOTIF_CHANNEL_ID)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setCategory(NotificationCompat.CATEGORY_REMINDER)
                    .setAutoCancel(true)
                    .apply {
                        if (pending != null) setContentIntent(pending)
                    }
                    .build()
                val notifId = USAGE_WARN_BASE_ID + ((pkg.hashCode() and 0x7FFFFFFF) % 300)
                nm.notify(notifId, notif)
            } catch (_: Exception) {}
        }

        private fun findActiveRooPolicy(
            rawJson: String,
            prefs: android.content.SharedPreferences,
            pkg: String,
            nowMs: Long
        ): JSONObject? {
            return try {
                val arr = JSONArray(rawJson)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    if (obj.optString("packageName") != pkg) continue
                    val expiresAtMs = obj.optLong("expiresAtMs", 0L)
                    if (expiresAtMs > 0L && nowMs >= expiresAtMs) {
                        continue
                    }
                    val canContinue = obj.optBoolean("canContinue", true)
                    if (canContinue) {
                        val graceUntil = prefs.getLong("$KEY_GRACE_PREFIX$pkg", 0L)
                        if (nowMs < graceUntil) {
                            continue
                        }
                    }
                    val src = obj.optString("sourceLabel", "")
                    return JSONObject(obj.toString()).apply {
                        put("interventionKind", "roo_discipline")
                        put("pauseDurationSeconds", 0)
                        put("cooldownGraceMinutes", 5)
                        put("hasActiveAppFast", src.contains("App Fast", ignoreCase = true))
                    }
                }
                null
            } catch (_: Exception) {
                null
            }
        }

        private fun findActiveBtcMindfulPause(
            context: Context,
            rawJson: String,
            prefs: android.content.SharedPreferences,
            pkg: String,
            nowMs: Long
        ): JSONObject? {
            return try {
                val cfg = JSONObject(rawJson)
                if (!cfg.optBoolean("isEnabled", false)) return null

                val pkgsArr = cfg.optJSONArray("monitoredPackages") ?: return null
                var isMonitored = false
                for (i in 0 until pkgsArr.length()) {
                    if (pkgsArr.optString(i) == pkg) {
                        isMonitored = true
                        break
                    }
                }
                if (!isMonitored) return null

                val configSnooze = cfg.optLong("snoozedUntilMs", 0L)
                val nativeSnooze = prefs.getLong(KEY_BTC_SNOOZED_UNTIL_MS, 0L)
                val effectiveSnooze = maxOf(configSnooze, nativeSnooze)
                if (effectiveSnooze > 0L && nowMs < effectiveSnooze) {
                    return null
                }

                if (cfg.optBoolean("vulnerableHoursOnly", false)) {
                    val startHour = cfg.optInt("vulnerableStartHour", 22).coerceIn(0, 23)
                    val endHour = cfg.optInt("vulnerableEndHour", 6).coerceIn(0, 23)
                    val currentHour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
                    val withinWindow = if (startHour == endHour) {
                        true
                    } else if (startHour > endHour) {
                        currentHour >= startHour || currentHour < endHour
                    } else {
                        currentHour in startHour until endHour
                    }
                    if (!withinWindow) return null
                }

                val strictBlockMode = cfg.optBoolean("strictBlockMode", false)
                if (!strictBlockMode) {
                    val graceUntil = prefs.getLong("$KEY_BTC_GRACE_PREFIX$pkg", 0L)
                    if (nowMs < graceUntil) {
                        return null
                    }
                }

                val namesObj = cfg.optJSONObject("monitoredAppNames")
                val resolvedName = namesObj?.optString(pkg)?.takeIf { it.isNotBlank() }
                    ?: resolvePackageLabel(context, pkg)
                val pauseSecs = cfg.optInt("pauseDurationSeconds", 4).coerceIn(3, 5)
                val graceMins = cfg.optInt("cooldownGraceMinutes", 15).coerceIn(1, 180)
                val myWhy = cfg.optString(
                    "myWhy",
                    "You chose to pause and check in with yourself before opening this app."
                )

                JSONObject().apply {
                    put("packageName", pkg)
                    put("appName", resolvedName)
                    put("interventionKind", "btc_mindful_pause")
                    put("sourceLabel", "Break the Cycle · Mindful App Pause")
                    put(
                        "title",
                        if (strictBlockMode) "Strict App Pause Active" else "Mindful Pause Check-In"
                    )
                    put(
                        "reason",
                        "Take one gentle breath before stepping in. Does opening this right now support how you want to feel?"
                    )
                    put("motivation", myWhy)
                    put("canContinue", !strictBlockMode)
                    put("pauseDurationSeconds", if (strictBlockMode) 0 else pauseSecs)
                    put("cooldownGraceMinutes", graceMins)
                }
            } catch (_: Exception) {
                null
            }
        }

        private fun resolvePackageLabel(context: Context, pkg: String): String {
            return try {
                val pm = context.packageManager
                pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
            } catch (_: Exception) {
                pkg
            }
        }

        private fun postHeadsUpShieldNotification(
            context: Context,
            shieldIntent: Intent,
            appName: String,
            title: String,
            reason: String,
            motivation: String
        ) {
            try {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val channel = NotificationChannel(
                        SHIELD_NOTIF_CHANNEL_ID,
                        "Nestin Mindful App Pause & Shield Alerts",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Immediate warning when opening an app paused in Break the Cycle or Roo Digital Discipline"
                    }
                    nm.createNotificationChannel(channel)
                }
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                val pending = PendingIntent.getActivity(context, SHIELD_NOTIF_ID, shieldIntent, flags)
                val bodyText = if (motivation.isNotBlank()) {
                    "$reason\n“$motivation”"
                } else {
                    reason
                }
                val notif = NotificationCompat.Builder(context, SHIELD_NOTIF_CHANNEL_ID)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle("$appName is paused · $title")
                    .setContentText(bodyText)
                    .setStyle(NotificationCompat.BigTextStyle().bigText(bodyText))
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setCategory(NotificationCompat.CATEGORY_ALARM)
                    .setAutoCancel(true)
                    .setContentIntent(pending)
                    .setFullScreenIntent(pending, true)
                    .build()
                nm.notify(SHIELD_NOTIF_ID, notif)
            } catch (_: Exception) {}
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }
        val pkg = event.packageName?.toString()?.trim() ?: return
        interceptPackageIfNeeded(applicationContext, pkg, fromAccessibility = true)
    }

    override fun onInterrupt() {
        // Nothing sensitive held in memory.
    }
}
