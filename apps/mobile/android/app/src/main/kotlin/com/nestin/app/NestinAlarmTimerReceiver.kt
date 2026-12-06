package com.nestin.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject

/**
 * Native Android exact alarm & timer receiver backed by [AlarmManager.setAlarmClock].
 *
 * Ensures wake-up alarms and active Custom Timer completions wake the screen,
 * post a high-priority `CATEGORY_ALARM` notification with `FullScreenIntent`
 * and actionable buttons, and cold-boot [MainActivity] directly into the
 * full-screen ringing overlay over the lock screen even if Nestin was killed.
 */
class NestinAlarmTimerReceiver : BroadcastReceiver() {

    companion object {
        const val PREFS_NAME = "nestin_native_alarm_timer"
        private const val KEY_ALARMS_JSON = "scheduled_alarms_json"
        private const val KEY_TIMERS_JSON = "scheduled_timers_json"

        private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
        private const val FLUTTER_ALARMS_KEY = "flutter.nestin_alarms_v1"

        const val ACTION_ALARM_TRIGGER = "com.nestin.app.ACTION_ALARM_TRIGGER"
        const val ACTION_TIMER_TRIGGER = "com.nestin.app.ACTION_TIMER_TRIGGER"
        const val ACTION_ALARM_SNOOZE = "com.nestin.app.ACTION_ALARM_SNOOZE"
        const val ACTION_ALARM_DISMISS = "com.nestin.app.ACTION_ALARM_DISMISS"
        const val ACTION_TIMER_ADD_1M = "com.nestin.app.ACTION_TIMER_ADD_1M"
        const val ACTION_TIMER_STOP = "com.nestin.app.ACTION_TIMER_STOP"
        const val ACTION_TIMER_PAUSE_RESUME = "com.nestin.app.ACTION_TIMER_PAUSE_RESUME"
        const val ACTION_POMODORO_PAUSE_RESUME = "com.nestin.app.ACTION_POMODORO_PAUSE_RESUME"
        const val ACTION_POMODORO_SKIP = "com.nestin.app.ACTION_POMODORO_SKIP"
        const val ACTION_POMODORO_STOP = "com.nestin.app.ACTION_POMODORO_STOP"

        const val EXTRA_ALARM_RINGING = "EXTRA_ALARM_RINGING"
        const val EXTRA_ALARM_ID = "EXTRA_ALARM_ID"
        const val EXTRA_OPEN_CHALLENGE = "EXTRA_OPEN_CHALLENGE"
        const val EXTRA_TIMER_RINGING = "EXTRA_TIMER_RINGING"
        const val EXTRA_TIMER_ID = "EXTRA_TIMER_ID"

        private const val EXTRA_TITLE = "extra_title"
        private const val EXTRA_BODY = "extra_body"
        private const val EXTRA_SNOOZE_MINS = "extra_snooze_mins"
        private const val EXTRA_CAN_SNOOZE = "extra_can_snooze"
        private const val EXTRA_HAS_CHALLENGE = "extra_has_challenge"
        private const val EXTRA_SNOOZE_LABEL = "extra_snooze_label"
        private const val EXTRA_DISMISS_LABEL = "extra_dismiss_label"
        private const val EXTRA_SOLVE_LABEL = "extra_solve_label"
        private const val EXTRA_ADD_1M_LABEL = "extra_add_1m_label"
        private const val EXTRA_STOP_LABEL = "extra_stop_label"

        const val ALARM_CHANNEL_ID = "nestin_alarm_channel"
        const val TIMER_ALERT_CHANNEL_ID = "nestin_timer_alert_channel"
        const val POMODORO_ONGOING_CHANNEL_ID = "nestin_pomodoro_ongoing_channel"
        const val TIMER_ONGOING_CHANNEL_ID = "nestin_timer_ongoing_channel"
        const val POMODORO_ONGOING_NOTIF_ID = 7770

        @Volatile
        var liveEventListener: ((Map<String, Any?>) -> Unit)? = null

        private fun alarmNotificationId(alarmId: String): Int =
            710000 + (alarmId.hashCode() and 0x7FFFF)

        private fun timerNotificationId(timerId: String): Int =
            790000 + (timerId.hashCode() and 0x7FFFF)

        private fun customTimerOngoingNotifId(timerId: String): Int =
            780000 + (timerId.hashCode() and 0xFFFF)

        private fun alarmRequestCode(alarmId: String): Int =
            510000 + (alarmId.hashCode() and 0x7FFFF)

        private fun timerRequestCode(timerId: String): Int =
            590000 + (timerId.hashCode() and 0x7FFFF)

        fun scheduleAlarmClock(
            context: Context,
            alarmId: String,
            triggerAtMs: Long,
            title: String,
            body: String,
            snoozeMinutes: Int,
            canSnooze: Boolean,
            hasChallenge: Boolean,
            snoozeLabel: String,
            dismissLabel: String,
            solveLabel: String
        ): Boolean {
            val appCtx = context.applicationContext
            val am = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
            if (triggerAtMs <= System.currentTimeMillis() - 1000L) return false

            val triggerIntent = Intent(appCtx, NestinAlarmTimerReceiver::class.java).apply {
                action = ACTION_ALARM_TRIGGER
                putExtra(EXTRA_ALARM_ID, alarmId)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_SNOOZE_MINS, snoozeMinutes)
                putExtra(EXTRA_CAN_SNOOZE, canSnooze)
                putExtra(EXTRA_HAS_CHALLENGE, hasChallenge)
                putExtra(EXTRA_SNOOZE_LABEL, snoozeLabel)
                putExtra(EXTRA_DISMISS_LABEL, dismissLabel)
                putExtra(EXTRA_SOLVE_LABEL, solveLabel)
            }
            val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val operationPi = PendingIntent.getBroadcast(
                appCtx,
                alarmRequestCode(alarmId),
                triggerIntent,
                pendingFlags
            )

            val showIntent = Intent(appCtx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val showPi = PendingIntent.getActivity(
                appCtx,
                alarmRequestCode(alarmId) + 1,
                showIntent,
                pendingFlags
            )

            val scheduled = try {
                val clockInfo = AlarmManager.AlarmClockInfo(triggerAtMs, showPi)
                am.setAlarmClock(clockInfo, operationPi)
                true
            } catch (_: SecurityException) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, operationPi)
                    } else {
                        am.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, operationPi)
                    }
                    true
                } catch (_: Exception) {
                    false
                }
            } catch (_: Exception) {
                false
            }

            if (scheduled) {
                upsertStoredEntry(
                    appCtx,
                    KEY_ALARMS_JSON,
                    alarmId,
                    JSONObject().apply {
                        put("id", alarmId)
                        put("triggerAtMs", triggerAtMs)
                        put("title", title)
                        put("body", body)
                        put("snoozeMinutes", snoozeMinutes)
                        put("canSnooze", canSnooze)
                        put("hasChallenge", hasChallenge)
                        put("snoozeLabel", snoozeLabel)
                        put("dismissLabel", dismissLabel)
                        put("solveLabel", solveLabel)
                    }
                )
            }
            return scheduled
        }

        fun cancelAlarmClock(context: Context, alarmId: String) {
            val appCtx = context.applicationContext
            val am = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val triggerIntent = Intent(appCtx, NestinAlarmTimerReceiver::class.java).apply {
                action = ACTION_ALARM_TRIGGER
            }
            val pi = PendingIntent.getBroadcast(
                appCtx,
                alarmRequestCode(alarmId),
                triggerIntent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pi != null) {
                am?.cancel(pi)
                pi.cancel()
            }
            removeStoredEntry(appCtx, KEY_ALARMS_JSON, alarmId)
            cancelRingingNotification(appCtx, alarmId = alarmId, timerId = null)
        }

        fun scheduleTimerClock(
            context: Context,
            timerId: String,
            triggerAtMs: Long,
            title: String,
            body: String,
            add1mLabel: String,
            stopLabel: String
        ): Boolean {
            val appCtx = context.applicationContext
            val am = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
            if (triggerAtMs <= System.currentTimeMillis()) return false

            val triggerIntent = Intent(appCtx, NestinAlarmTimerReceiver::class.java).apply {
                action = ACTION_TIMER_TRIGGER
                putExtra(EXTRA_TIMER_ID, timerId)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_ADD_1M_LABEL, add1mLabel)
                putExtra(EXTRA_STOP_LABEL, stopLabel)
            }
            val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val operationPi = PendingIntent.getBroadcast(
                appCtx,
                timerRequestCode(timerId),
                triggerIntent,
                pendingFlags
            )

            val showIntent = Intent(appCtx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val showPi = PendingIntent.getActivity(
                appCtx,
                timerRequestCode(timerId) + 1,
                showIntent,
                pendingFlags
            )

            val scheduled = try {
                val clockInfo = AlarmManager.AlarmClockInfo(triggerAtMs, showPi)
                am.setAlarmClock(clockInfo, operationPi)
                true
            } catch (_: SecurityException) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, operationPi)
                    } else {
                        am.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, operationPi)
                    }
                    true
                } catch (_: Exception) {
                    false
                }
            } catch (_: Exception) {
                false
            }

            if (scheduled) {
                upsertStoredEntry(
                    appCtx,
                    KEY_TIMERS_JSON,
                    timerId,
                    JSONObject().apply {
                        put("id", timerId)
                        put("triggerAtMs", triggerAtMs)
                        put("title", title)
                        put("body", body)
                        put("add1mLabel", add1mLabel)
                        put("stopLabel", stopLabel)
                    }
                )
            }
            return scheduled
        }

        fun cancelTimerClock(context: Context, timerId: String) {
            val appCtx = context.applicationContext
            val am = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val triggerIntent = Intent(appCtx, NestinAlarmTimerReceiver::class.java).apply {
                action = ACTION_TIMER_TRIGGER
            }
            val pi = PendingIntent.getBroadcast(
                appCtx,
                timerRequestCode(timerId),
                triggerIntent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pi != null) {
                am?.cancel(pi)
                pi.cancel()
            }
            removeStoredEntry(appCtx, KEY_TIMERS_JSON, timerId)
            cancelRingingNotification(appCtx, alarmId = null, timerId = timerId)
        }

        fun cancelRingingNotification(context: Context, alarmId: String?, timerId: String?) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            if (!alarmId.isNullOrBlank()) {
                nm.cancel(alarmNotificationId(alarmId))
            }
            if (!timerId.isNullOrBlank()) {
                nm.cancel(timerNotificationId(timerId))
            }
        }

        private fun ensureSilentOngoingChannel(
            nm: NotificationManager,
            channelId: String,
            name: String,
            descriptionText: String
        ) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    channelId,
                    name,
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = descriptionText
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(channel)
            }
        }

        fun showPomodoroOngoingNotification(
            context: Context,
            title: String,
            body: String,
            isPaused: Boolean,
            endAtMs: Long,
            totalSeconds: Int,
            elapsedSeconds: Int,
            pauseResumeLabel: String,
            skipLabel: String,
            stopLabel: String
        ) {
            val appCtx = context.applicationContext
            val nm = appCtx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            ensureSilentOngoingChannel(
                nm,
                POMODORO_ONGOING_CHANNEL_ID,
                "Pomodoro Countdown",
                "Silent live countdown for active focus sessions"
            )

            val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = Uri.parse("nestin://timers?tab=0")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val contentPi = PendingIntent.getActivity(appCtx, 7770, openIntent, piFlags)

            fun actionPi(actionName: String, requestCode: Int): PendingIntent {
                val i = Intent(appCtx, NestinAlarmTimerReceiver::class.java).apply {
                    action = actionName
                }
                return PendingIntent.getBroadcast(appCtx, requestCode, i, piFlags)
            }

            val builder = NotificationCompat.Builder(appCtx, POMODORO_ONGOING_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_widget_alarm)
                .setContentTitle(title)
                .setContentText(body)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setSilent(true)
                .setAutoCancel(false)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setCategory(NotificationCompat.CATEGORY_PROGRESS)
                .setContentIntent(contentPi)
                .addAction(0, pauseResumeLabel, actionPi(ACTION_POMODORO_PAUSE_RESUME, 7771))
                .addAction(0, skipLabel, actionPi(ACTION_POMODORO_SKIP, 7772))
                .addAction(0, stopLabel, actionPi(ACTION_POMODORO_STOP, 7773))

            if (!isPaused && endAtMs > 0L) {
                builder
                    .setShowWhen(true)
                    .setUsesChronometer(true)
                    .setChronometerCountDown(true)
                    .setWhen(endAtMs)
            } else {
                builder
                    .setShowWhen(false)
                    .setUsesChronometer(false)
            }

            if (totalSeconds > 0) {
                builder.setProgress(totalSeconds, elapsedSeconds.coerceIn(0, totalSeconds), false)
            }

            try {
                nm.notify(POMODORO_ONGOING_NOTIF_ID, builder.build())
            } catch (_: SecurityException) {}
        }

        fun cancelPomodoroOngoingNotification(context: Context) {
            val nm = context.applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            nm.cancel(POMODORO_ONGOING_NOTIF_ID)
        }

        fun showCustomTimerOngoingNotification(
            context: Context,
            timerId: String,
            title: String,
            body: String,
            isPaused: Boolean,
            endAtMs: Long,
            totalSeconds: Int,
            elapsedSeconds: Int,
            pauseResumeLabel: String,
            add1mLabel: String,
            stopLabel: String
        ) {
            if (timerId.isBlank()) return
            val appCtx = context.applicationContext
            val nm = appCtx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            ensureSilentOngoingChannel(
                nm,
                TIMER_ONGOING_CHANNEL_ID,
                "Active Timers",
                "Live countdown and controls for running timers"
            )

            val notifId = customTimerOngoingNotifId(timerId)
            val baseReq = notifId * 10
            val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

            val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = Uri.parse("nestin://timers?tab=1")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val contentPi = PendingIntent.getActivity(appCtx, baseReq, openIntent, piFlags)

            fun actionPi(actionName: String, offset: Int): PendingIntent {
                val i = Intent(appCtx, NestinAlarmTimerReceiver::class.java).apply {
                    action = actionName
                    putExtra(EXTRA_TIMER_ID, timerId)
                }
                return PendingIntent.getBroadcast(appCtx, baseReq + offset, i, piFlags)
            }

            val builder = NotificationCompat.Builder(appCtx, TIMER_ONGOING_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_widget_alarm)
                .setContentTitle(title)
                .setContentText(body)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setSilent(true)
                .setAutoCancel(false)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setCategory(NotificationCompat.CATEGORY_PROGRESS)
                .setContentIntent(contentPi)
                .addAction(0, pauseResumeLabel, actionPi(ACTION_TIMER_PAUSE_RESUME, 1))
                .addAction(0, add1mLabel, actionPi(ACTION_TIMER_ADD_1M, 2))
                .addAction(0, stopLabel, actionPi(ACTION_TIMER_STOP, 3))

            if (!isPaused && endAtMs > 0L) {
                builder
                    .setShowWhen(true)
                    .setUsesChronometer(true)
                    .setChronometerCountDown(true)
                    .setWhen(endAtMs)
            } else {
                builder
                    .setShowWhen(false)
                    .setUsesChronometer(false)
            }

            if (totalSeconds > 0) {
                builder.setProgress(totalSeconds, elapsedSeconds.coerceIn(0, totalSeconds), false)
            }

            try {
                nm.notify(notifId, builder.build())
            } catch (_: SecurityException) {}
        }

        fun cancelCustomTimerOngoingNotification(context: Context, timerId: String) {
            if (timerId.isBlank()) return
            val nm = context.applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            nm.cancel(customTimerOngoingNotifId(timerId))
        }

        private fun upsertStoredEntry(context: Context, prefKey: String, id: String, entry: JSONObject) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(prefKey, "[]") ?: "[]"
            val arr = try { JSONArray(raw) } catch (_: Exception) { JSONArray() }
            val next = JSONArray()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optString("id") != id) {
                    next.put(obj)
                }
            }
            next.put(entry)
            prefs.edit().putString(prefKey, next.toString()).apply()
        }

        private fun removeStoredEntry(context: Context, prefKey: String, id: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(prefKey, "[]") ?: "[]"
            val arr = try { JSONArray(raw) } catch (_: Exception) { return }
            val next = JSONArray()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optString("id") != id) {
                    next.put(obj)
                }
            }
            prefs.edit().putString(prefKey, next.toString()).apply()
        }

        private fun restoreScheduledClocksAfterBoot(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val now = System.currentTimeMillis()

            val alarmsRaw = prefs.getString(KEY_ALARMS_JSON, "[]") ?: "[]"
            try {
                val arr = JSONArray(alarmsRaw)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val triggerAt = obj.optLong("triggerAtMs", 0L)
                    if (triggerAt > now) {
                        scheduleAlarmClock(
                            context = context,
                            alarmId = obj.optString("id"),
                            triggerAtMs = triggerAt,
                            title = obj.optString("title", "Alarm"),
                            body = obj.optString("body", ""),
                            snoozeMinutes = obj.optInt("snoozeMinutes", 9),
                            canSnooze = obj.optBoolean("canSnooze", true),
                            hasChallenge = obj.optBoolean("hasChallenge", false),
                            snoozeLabel = obj.optString("snoozeLabel", "Snooze"),
                            dismissLabel = obj.optString("dismissLabel", "Dismiss"),
                            solveLabel = obj.optString("solveLabel", "Solve to Dismiss")
                        )
                    }
                }
            } catch (_: Exception) {}

            val timersRaw = prefs.getString(KEY_TIMERS_JSON, "[]") ?: "[]"
            try {
                val arr = JSONArray(timersRaw)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val triggerAt = obj.optLong("triggerAtMs", 0L)
                    if (triggerAt > now) {
                        scheduleTimerClock(
                            context = context,
                            timerId = obj.optString("id"),
                            triggerAtMs = triggerAt,
                            title = obj.optString("title", "Timer"),
                            body = obj.optString("body", ""),
                            add1mLabel = obj.optString("add1mLabel", "+1m"),
                            stopLabel = obj.optString("stopLabel", "Stop")
                        )
                    }
                }
            } catch (_: Exception) {}
        }
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        val appCtx = context.applicationContext

        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                restoreScheduledClocksAfterBoot(appCtx)
            }
            ACTION_ALARM_TRIGGER -> handleAlarmTrigger(appCtx, intent)
            ACTION_TIMER_TRIGGER -> handleTimerTrigger(appCtx, intent)
            ACTION_ALARM_SNOOZE -> handleAlarmSnoozeAction(appCtx, intent)
            ACTION_ALARM_DISMISS -> handleAlarmDismissAction(appCtx, intent)
            ACTION_TIMER_ADD_1M -> handleTimerAction(appCtx, intent, "add1m")
            ACTION_TIMER_STOP -> handleTimerAction(appCtx, intent, "stop")
            ACTION_TIMER_PAUSE_RESUME -> handleTimerAction(appCtx, intent, "togglePause")
            ACTION_POMODORO_PAUSE_RESUME -> handlePomodoroAction(appCtx, "togglePause")
            ACTION_POMODORO_SKIP -> handlePomodoroAction(appCtx, "skip")
            ACTION_POMODORO_STOP -> handlePomodoroAction(appCtx, "stop")
        }
    }

    private fun acquireBriefWakeLock(context: Context) {
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            val wl = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                "nestin:alarm_timer_wake"
            )
            wl.setReferenceCounted(false)
            wl.acquire(15_000L)
        } catch (_: Exception) {
            try {
                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
                val wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "nestin:alarm_timer_partial")
                wl.setReferenceCounted(false)
                wl.acquire(15_000L)
            } catch (_: Exception) {}
        }
    }

    private fun handleAlarmTrigger(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra(EXTRA_ALARM_ID)?.takeIf { it.isNotBlank() } ?: return
        acquireBriefWakeLock(context)
        removeStoredEntry(context, KEY_ALARMS_JSON, alarmId)

        val title = intent.getStringExtra(EXTRA_TITLE) ?: "Alarm"
        val body = intent.getStringExtra(EXTRA_BODY) ?: ""
        val snoozeMins = intent.getIntExtra(EXTRA_SNOOZE_MINS, 9).coerceAtLeast(1)
        val canSnooze = intent.getBooleanExtra(EXTRA_CAN_SNOOZE, true)
        val hasChallenge = intent.getBooleanExtra(EXTRA_HAS_CHALLENGE, false)
        val snoozeLabel = intent.getStringExtra(EXTRA_SNOOZE_LABEL) ?: "Snooze ${snoozeMins}m"
        val dismissLabel = intent.getStringExtra(EXTRA_DISMISS_LABEL) ?: "Dismiss"
        val solveLabel = intent.getStringExtra(EXTRA_SOLVE_LABEL) ?: "Solve to Dismiss"

        val fullScreenIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_ALARM_RINGING, true)
            putExtra(EXTRA_ALARM_ID, alarmId)
            putExtra("nestin_alarm_fullscreen", true)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val fullScreenPi = PendingIntent.getActivity(
            context,
            alarmNotificationId(alarmId),
            fullScreenIntent,
            piFlags
        )

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        if (nm != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    ALARM_CHANNEL_ID,
                    "Nestin Alarms",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Critical full-screen alerts for wake-up alarms"
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    setBypassDnd(true)
                }
                nm.createNotificationChannel(channel)
            }

            val builder = NotificationCompat.Builder(context, ALARM_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_widget_alarm)
                .setContentTitle(title)
                .setContentText(body)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setOngoing(true)
                .setAutoCancel(false)
                .setContentIntent(fullScreenPi)
                .setFullScreenIntent(fullScreenPi, true)

            if (canSnooze) {
                val snoozeIntent = Intent(context, NestinAlarmTimerReceiver::class.java).apply {
                    action = ACTION_ALARM_SNOOZE
                    putExtra(EXTRA_ALARM_ID, alarmId)
                    putExtra(EXTRA_SNOOZE_MINS, snoozeMins)
                    putExtra(EXTRA_TITLE, title)
                    putExtra(EXTRA_BODY, body)
                    putExtra(EXTRA_HAS_CHALLENGE, hasChallenge)
                }
                val snoozePi = PendingIntent.getBroadcast(
                    context,
                    alarmNotificationId(alarmId) + 1,
                    snoozeIntent,
                    piFlags
                )
                builder.addAction(0, snoozeLabel, snoozePi)
            }

            if (hasChallenge) {
                val solveIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra(EXTRA_ALARM_RINGING, true)
                    putExtra(EXTRA_ALARM_ID, alarmId)
                    putExtra(EXTRA_OPEN_CHALLENGE, true)
                    putExtra("nestin_alarm_fullscreen", true)
                }
                val solvePi = PendingIntent.getActivity(
                    context,
                    alarmNotificationId(alarmId) + 2,
                    solveIntent,
                    piFlags
                )
                builder.addAction(0, solveLabel, solvePi)
            } else {
                val dismissIntent = Intent(context, NestinAlarmTimerReceiver::class.java).apply {
                    action = ACTION_ALARM_DISMISS
                    putExtra(EXTRA_ALARM_ID, alarmId)
                }
                val dismissPi = PendingIntent.getBroadcast(
                    context,
                    alarmNotificationId(alarmId) + 3,
                    dismissIntent,
                    piFlags
                )
                builder.addAction(0, dismissLabel, dismissPi)
            }

            try {
                nm.notify(alarmNotificationId(alarmId), builder.build())
            } catch (_: SecurityException) {}
        }

        val listener = liveEventListener
        if (listener != null) {
            listener(
                mapOf(
                    "event" to "alarmRinging",
                    "id" to alarmId,
                    "openChallenge" to false
                )
            )
        }

        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val isInteractive = pm?.isInteractive ?: true
        val canDrawOverlays = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
        if (!isInteractive || canDrawOverlays) {
            try {
                context.startActivity(fullScreenIntent)
            } catch (_: Exception) {}
        }
    }

    private fun handleTimerTrigger(context: Context, intent: Intent) {
        val timerId = intent.getStringExtra(EXTRA_TIMER_ID)?.takeIf { it.isNotBlank() } ?: return
        acquireBriefWakeLock(context)
        removeStoredEntry(context, KEY_TIMERS_JSON, timerId)

        val title = intent.getStringExtra(EXTRA_TITLE) ?: "Timer Complete"
        val body = intent.getStringExtra(EXTRA_BODY) ?: "00:00"
        val add1mLabel = intent.getStringExtra(EXTRA_ADD_1M_LABEL) ?: "+1m"
        val stopLabel = intent.getStringExtra(EXTRA_STOP_LABEL) ?: "Stop"

        val fullScreenIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_TIMER_RINGING, true)
            putExtra(EXTRA_TIMER_ID, timerId)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val fullScreenPi = PendingIntent.getActivity(
            context,
            timerNotificationId(timerId),
            fullScreenIntent,
            piFlags
        )

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        if (nm != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    TIMER_ALERT_CHANNEL_ID,
                    "Nestin Timer Alerts",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Full-screen alert when a countdown timer reaches 00:00"
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(channel)
            }

            val add1mIntent = Intent(context, NestinAlarmTimerReceiver::class.java).apply {
                action = ACTION_TIMER_ADD_1M
                putExtra(EXTRA_TIMER_ID, timerId)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_ADD_1M_LABEL, add1mLabel)
                putExtra(EXTRA_STOP_LABEL, stopLabel)
            }
            val add1mPi = PendingIntent.getBroadcast(
                context,
                timerNotificationId(timerId) + 1,
                add1mIntent,
                piFlags
            )

            val stopIntent = Intent(context, NestinAlarmTimerReceiver::class.java).apply {
                action = ACTION_TIMER_STOP
                putExtra(EXTRA_TIMER_ID, timerId)
            }
            val stopPi = PendingIntent.getBroadcast(
                context,
                timerNotificationId(timerId) + 2,
                stopIntent,
                piFlags
            )

            val notif = NotificationCompat.Builder(context, TIMER_ALERT_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_widget_alarm)
                .setContentTitle(title)
                .setContentText(body)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setOngoing(true)
                .setAutoCancel(false)
                .setContentIntent(fullScreenPi)
                .setFullScreenIntent(fullScreenPi, true)
                .addAction(0, add1mLabel, add1mPi)
                .addAction(0, stopLabel, stopPi)
                .build()

            try {
                nm.notify(timerNotificationId(timerId), notif)
            } catch (_: SecurityException) {}
        }

        liveEventListener?.invoke(
            mapOf(
                "event" to "timerRinging",
                "id" to timerId
            )
        )

        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val isInteractive = pm?.isInteractive ?: true
        val canDrawOverlays = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
        if (!isInteractive || canDrawOverlays) {
            try {
                context.startActivity(fullScreenIntent)
            } catch (_: Exception) {}
        }
    }

    private fun handleAlarmSnoozeAction(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra(EXTRA_ALARM_ID)?.takeIf { it.isNotBlank() } ?: return
        val snoozeMins = intent.getIntExtra(EXTRA_SNOOZE_MINS, 9).coerceAtLeast(1)
        cancelRingingNotification(context, alarmId = alarmId, timerId = null)

        val listener = liveEventListener
        if (listener != null) {
            listener(
                mapOf(
                    "event" to "alarmSnooze",
                    "id" to alarmId
                )
            )
            return
        }

        // Killed-app background fallback: schedule snoozed AlarmClock directly
        val snoozeAtMs = System.currentTimeMillis() + snoozeMins * 60_000L
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "Alarm"
        val body = intent.getStringExtra(EXTRA_BODY) ?: ""
        val hasChallenge = intent.getBooleanExtra(EXTRA_HAS_CHALLENGE, false)
        updateStoredFlutterAlarmWhenKilled(context, alarmId, snoozedUntilMs = snoozeAtMs, dismissed = false)
        scheduleAlarmClock(
            context = context,
            alarmId = alarmId,
            triggerAtMs = snoozeAtMs,
            title = title,
            body = body,
            snoozeMinutes = snoozeMins,
            canSnooze = true,
            hasChallenge = hasChallenge,
            snoozeLabel = "Snooze ${snoozeMins}m",
            dismissLabel = "Dismiss",
            solveLabel = "Solve to Dismiss"
        )
    }

    private fun handleAlarmDismissAction(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra(EXTRA_ALARM_ID)?.takeIf { it.isNotBlank() } ?: return
        cancelAlarmClock(context, alarmId)

        val listener = liveEventListener
        if (listener != null) {
            listener(
                mapOf(
                    "event" to "alarmDismiss",
                    "id" to alarmId
                )
            )
            return
        }
        updateStoredFlutterAlarmWhenKilled(context, alarmId, snoozedUntilMs = null, dismissed = true)
    }

    private fun handlePomodoroAction(context: Context, actionName: String) {
        if (actionName == "stop") {
            cancelPomodoroOngoingNotification(context)
        }
        val listener = liveEventListener
        if (listener != null) {
            listener(
                mapOf(
                    "event" to "pomodoroAction",
                    "action" to actionName
                )
            )
        }
    }

    private fun handleTimerAction(context: Context, intent: Intent, actionName: String) {
        val timerId = intent.getStringExtra(EXTRA_TIMER_ID)?.takeIf { it.isNotBlank() } ?: return
        if (actionName == "stop") {
            cancelRingingNotification(context, alarmId = null, timerId = timerId)
            cancelCustomTimerOngoingNotification(context, timerId)
        } else if (actionName == "add1m") {
            cancelRingingNotification(context, alarmId = null, timerId = timerId)
        }
        val listener = liveEventListener
        if (listener != null) {
            listener(
                mapOf(
                    "event" to "timerAction",
                    "action" to actionName,
                    "id" to timerId
                )
            )
            return
        }
        if (actionName == "add1m") {
            val triggerAt = System.currentTimeMillis() + 60_000L
            scheduleTimerClock(
                context = context,
                timerId = timerId,
                triggerAtMs = triggerAt,
                title = intent.getStringExtra(EXTRA_TITLE) ?: "Timer",
                body = intent.getStringExtra(EXTRA_BODY) ?: "00:00",
                add1mLabel = intent.getStringExtra(EXTRA_ADD_1M_LABEL) ?: "+1m",
                stopLabel = intent.getStringExtra(EXTRA_STOP_LABEL) ?: "Stop"
            )
        } else if (actionName == "stop") {
            cancelTimerClock(context, timerId)
        }
    }

    private fun updateStoredFlutterAlarmWhenKilled(
        context: Context,
        alarmId: String,
        snoozedUntilMs: Long?,
        dismissed: Boolean
    ) {
        try {
            val fPrefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
            val raw = fPrefs.getString(FLUTTER_ALARMS_KEY, null) ?: return
            val arr = JSONArray(raw)
            var mutated = false
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optString("id") == alarmId) {
                    if (snoozedUntilMs != null) {
                        val iso = java.time.Instant.ofEpochMilli(snoozedUntilMs).toString()
                        obj.put("snoozeUntil", iso)
                        obj.put("snoozeCount", obj.optInt("snoozeCount", 0) + 1)
                    } else if (dismissed) {
                        obj.remove("snoozeUntil")
                        obj.put("snoozeCount", 0)
                        val scheduleObj = obj.optJSONObject("schedule")
                        if (scheduleObj?.optString("type") == "oneTime") {
                            obj.put("isEnabled", false)
                        }
                    }
                    mutated = true
                    break
                }
            }
            if (mutated) {
                fPrefs.edit().putString(FLUTTER_ALARMS_KEY, arr.toString()).apply()
            }
        } catch (_: Exception) {}
    }
}
