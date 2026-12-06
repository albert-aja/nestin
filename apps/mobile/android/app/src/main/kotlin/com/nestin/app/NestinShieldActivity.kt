package com.nestin.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Calm, borderless True Neutral Charcoal sanctuary intervention screen displayed by
 * [NestinAppShieldService] or the foreground watcher when a user opens an app paused in
 * Seren's Break the Cycle (`BTC-02` Mindful App Pause) or restricted by Roo Digital Discipline
 * (Focus Lock, App Fast, or Daily Usage Limits).
 *
 * Surface palette: `#1C1C1F` borderless card on `#101012` neutral charcoal backdrop,
 * Roo Clean Coral (`#E8725E`) primary pill, and quiet borderless ghost actions.
 */
class NestinShieldActivity : Activity() {

    companion object {
        const val EXTRA_PACKAGE_NAME = "packageName"
        const val EXTRA_APP_NAME = "appName"
        const val EXTRA_INTERVENTION_KIND = "interventionKind"
        const val EXTRA_SOURCE_LABEL = "sourceLabel"
        const val EXTRA_TITLE = "title"
        const val EXTRA_REASON = "reason"
        const val EXTRA_MOTIVATION = "motivation"
        const val EXTRA_CAN_CONTINUE = "canContinue"
        const val EXTRA_PAUSE_SECONDS = "pauseDurationSeconds"
        const val EXTRA_GRACE_MINUTES = "cooldownGraceMinutes"
        const val EXTRA_HAS_APP_FAST = "hasActiveAppFast"
    }

    private var canContinue = false
    private var targetPackage = ""
    private var interventionKind = "roo_discipline"
    private var pauseSecondsLeft = 0
    private var graceMinutes = 5
    private val countdownHandler = Handler(Looper.getMainLooper())
    private var countdownRunnable: Runnable? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        renderFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        if (intent != null) {
            setIntent(intent)
            renderFromIntent(intent)
        }
    }

    override fun onDestroy() {
        stopCountdown()
        super.onDestroy()
    }

    private fun stopCountdown() {
        countdownRunnable?.let { countdownHandler.removeCallbacks(it) }
        countdownRunnable = null
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        // Never allow system Back to pop straight back into a paused/restricted app.
        goHome()
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()

    private fun renderFromIntent(intent: Intent) {
        stopCountdown()
        targetPackage = intent.getStringExtra(EXTRA_PACKAGE_NAME) ?: ""
        val appName = intent.getStringExtra(EXTRA_APP_NAME)?.takeIf { it.isNotBlank() }
            ?: targetPackage
        interventionKind = intent.getStringExtra(EXTRA_INTERVENTION_KIND) ?: "roo_discipline"
        val isBtc = interventionKind == "btc_mindful_pause"
        val sourceLabel = intent.getStringExtra(EXTRA_SOURCE_LABEL)
            ?: if (isBtc) "Break the Cycle · Mindful Pause" else "Digital Discipline"
        val ruleTitle = intent.getStringExtra(EXTRA_TITLE)
            ?: if (isBtc) "Mindful Pause Check-In" else "Focus Guard Active"
        val reason = intent.getStringExtra(EXTRA_REASON)
            ?: if (isBtc) {
                "Take one gentle breath before stepping in. Does opening this right now support how you want to feel?"
            } else {
                "Take a calm pause and return to what matters right now."
            }
        val motivation = intent.getStringExtra(EXTRA_MOTIVATION) ?: ""
        val hasAppFast = intent.getBooleanExtra(EXTRA_HAS_APP_FAST, false) ||
            sourceLabel.contains("App Fast", ignoreCase = true)
        canContinue = intent.getBooleanExtra(EXTRA_CAN_CONTINUE, false)
        pauseSecondsLeft = if (canContinue) {
            intent.getIntExtra(EXTRA_PAUSE_SECONDS, if (isBtc) 4 else 0).coerceAtLeast(0)
        } else {
            0
        }
        graceMinutes = intent.getIntExtra(EXTRA_GRACE_MINUTES, if (isBtc) 15 else 5).coerceAtLeast(1)

        // True Neutral Charcoal open-canvas tokens (#101012 backdrop, #1C1C1F borderless card)
        val primaryPillHex = if (isBtc) "#9B8AFB" else "#E8725E"
        val subtleCaptionHex = if (isBtc) "#B4A9FC" else "#9A9AA2"

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#101012"))
            setPadding(dp(24), dp(32), dp(24), dp(32))
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(26), dp(28), dp(26), dp(22))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1C1C1F"))
                cornerRadius = dp(24).toFloat()
            }
        }

        val mascotView = ImageView(this).apply {
            setImageResource(
                if (isBtc) {
                    R.drawable.mascot_widget_seren_you_go
                } else {
                    R.drawable.mascot_widget_roo_planning
                }
            )
            scaleType = ImageView.ScaleType.FIT_CENTER
        }
        card.addView(
            mascotView,
            LinearLayout.LayoutParams(dp(72), dp(72)).apply {
                bottomMargin = dp(14)
            }
        )

        val heading = TextView(this).apply {
            text = "$appName is paused"
            textSize = 20f
            gravity = Gravity.CENTER
            setTypeface(Typeface.SANS_SERIF, Typeface.BOLD)
            setTextColor(Color.parseColor("#F2F2F4"))
        }
        card.addView(
            heading,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(6) }
        )

        val contextLine = TextView(this).apply {
            text = ruleTitle
            textSize = 14f
            gravity = Gravity.CENTER
            setTypeface(Typeface.SANS_SERIF, Typeface.NORMAL)
            setTextColor(Color.parseColor(subtleCaptionHex))
        }
        card.addView(
            contextLine,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(10) }
        )

        val body = TextView(this).apply {
            text = reason
            textSize = 13f
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#9A9AA2"))
        }
        card.addView(
            body,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16) }
        )

        if (motivation.isNotBlank()) {
            val quoteText = if (isBtc) "“$motivation”" else "“$motivation”"
            val quoteView = TextView(this).apply {
                text = quoteText
                textSize = 12.5f
                gravity = Gravity.CENTER
                setTypeface(Typeface.SANS_SERIF, Typeface.ITALIC)
                setTextColor(Color.parseColor("#F2F2F4"))
                setPadding(dp(16), dp(12), dp(16), dp(12))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#232328"))
                    cornerRadius = dp(14).toFloat()
                }
            }
            card.addView(
                quoteView,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(16) }
            )
        }

        if (!isBtc && canContinue && hasAppFast) {
            val fastWarn = TextView(this).apply {
                text = "Continuing breaks your active App Fast and marks it as FAILED."
                textSize = 11.5f
                gravity = Gravity.CENTER
                setTextColor(Color.parseColor("#E8725E"))
            }
            card.addView(
                fastWarn,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(14) }
            )
        }

        val primaryBtn = Button(this).apply {
            text = if (isBtc) "Step Back — Urge Support" else "Back to Focus"
            isAllCaps = false
            textSize = 14.5f
            setTypeface(Typeface.SANS_SERIF, Typeface.BOLD)
            setTextColor(Color.WHITE)
            stateListAnimator = null
            elevation = 0f
            setPadding(dp(20), dp(12), dp(20), dp(12))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(primaryPillHex))
                cornerRadius = dp(999).toFloat()
            }
            setOnClickListener {
                if (isBtc) {
                    recordBtcStepBackAndOpenSupport()
                } else {
                    openNestin()
                }
            }
        }
        card.addView(
            primaryBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(8) }
        )

        val homeBtn = Button(this).apply {
            text = "Go to Home Screen"
            isAllCaps = false
            textSize = 13.5f
            setTypeface(Typeface.SANS_SERIF, Typeface.NORMAL)
            setTextColor(Color.parseColor("#F2F2F4"))
            stateListAnimator = null
            elevation = 0f
            background = GradientDrawable().apply {
                setColor(Color.TRANSPARENT)
                cornerRadius = dp(999).toFloat()
            }
            setOnClickListener { goHome() }
        }
        card.addView(
            homeBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        if (canContinue) {
            val continueBtn = Button(this).apply {
                isAllCaps = false
                textSize = 12.5f
                stateListAnimator = null
                elevation = 0f
                background = GradientDrawable().apply {
                    setColor(Color.TRANSPARENT)
                    cornerRadius = dp(999).toFloat()
                }
                setOnClickListener {
                    if (pauseSecondsLeft > 0) return@setOnClickListener
                    if (targetPackage.isNotBlank()) {
                        val prefs = applicationContext.getSharedPreferences(
                            NestinAppShieldService.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        if (isBtc) {
                            val until = System.currentTimeMillis() + (graceMinutes * 60_000L)
                            prefs.edit()
                                .putLong("${NestinAppShieldService.KEY_BTC_GRACE_PREFIX}$targetPackage", until)
                                .apply()
                        } else {
                            val until = System.currentTimeMillis() + NestinAppShieldService.REMINDER_GRACE_MS
                            prefs.edit()
                                .putLong("${NestinAppShieldService.KEY_GRACE_PREFIX}$targetPackage", until)
                                .putLong("bypassed_at_$targetPackage", System.currentTimeMillis())
                                .apply()
                        }
                    }
                    finish()
                }
            }

            fun updateContinueButtonLabel() {
                if (pauseSecondsLeft > 0) {
                    continueBtn.isEnabled = false
                    continueBtn.setTextColor(Color.parseColor("#787880"))
                    continueBtn.text = if (isBtc) {
                        "Continue with intention (${pauseSecondsLeft}s)"
                    } else {
                        "Pause 5 min (${pauseSecondsLeft}s)"
                    }
                } else {
                    continueBtn.isEnabled = true
                    continueBtn.setTextColor(
                        Color.parseColor(if (hasAppFast && !isBtc) "#E8725E" else "#787880")
                    )
                    continueBtn.text = if (isBtc) {
                        "I have a clear purpose · Continue (${graceMinutes}m)"
                    } else if (hasAppFast) {
                        "Pause 5 min (Marks App Fast FAILED)"
                    } else {
                        "Pause 5 min"
                    }
                }
            }

            updateContinueButtonLabel()
            card.addView(
                continueBtn,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            if (pauseSecondsLeft > 0) {
                val runnable = object : Runnable {
                    override fun run() {
                        if (isFinishing || isDestroyed) return
                        pauseSecondsLeft = (pauseSecondsLeft - 1).coerceAtLeast(0)
                        updateContinueButtonLabel()
                        if (pauseSecondsLeft > 0) {
                            countdownHandler.postDelayed(this, 1000L)
                        }
                    }
                }
                countdownRunnable = runnable
                countdownHandler.postDelayed(runnable, 1000L)
            }

            if (isBtc) {
                val snoozeBtn = Button(this).apply {
                    text = "Snooze Mindful Pause for 1 hour"
                    isAllCaps = false
                    textSize = 12f
                    stateListAnimator = null
                    elevation = 0f
                    setTextColor(Color.parseColor("#787880"))
                    background = GradientDrawable().apply {
                        setColor(Color.TRANSPARENT)
                        cornerRadius = dp(999).toFloat()
                    }
                    setOnClickListener {
                        val prefs = applicationContext.getSharedPreferences(
                            NestinAppShieldService.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        val until = System.currentTimeMillis() + 3600_000L
                        prefs.edit()
                            .putLong(NestinAppShieldService.KEY_BTC_SNOOZED_UNTIL_MS, until)
                            .apply()
                        finish()
                    }
                }
                card.addView(
                    snoozeBtn,
                    LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT,
                        LinearLayout.LayoutParams.WRAP_CONTENT
                    )
                )
            }
        }

        root.addView(
            card,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )
        setContentView(root)
    }

    private fun recordBtcStepBackAndOpenSupport() {
        val prefs = applicationContext.getSharedPreferences(
            NestinAppShieldService.PREFS_NAME,
            Context.MODE_PRIVATE
        )
        val prev = prefs.getInt(NestinAppShieldService.KEY_BTC_STEP_BACK_COUNT, 0)
        prefs.edit().putInt(NestinAppShieldService.KEY_BTC_STEP_BACK_COUNT, prev + 1).apply()

        val deepLinkIntent = Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("nestin://mental_wellness?layer=3&urge_support=1&pkg=$targetPackage")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        try {
            startActivity(deepLinkIntent)
        } catch (_: Exception) {
            openNestin()
            return
        }
        finish()
    }

    private fun openNestin() {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        if (launchIntent != null) {
            startActivity(launchIntent)
        }
        finish()
    }

    private fun goHome() {
        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(homeIntent)
        finish()
    }
}
