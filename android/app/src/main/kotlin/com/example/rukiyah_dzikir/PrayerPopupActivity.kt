package com.example.rukiyah_dzikir

import android.animation.AnimatorSet
import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.AccelerateDecelerateInterpolator
import android.view.animation.OvershootInterpolator
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

class PrayerPopupActivity : Activity() {
    private val handler = Handler(Looper.getMainLooper())
    private var floatAnimator: ObjectAnimator? = null
    private var pulseXAnimator: ObjectAnimator? = null
    private var pulseYAnimator: ObjectAnimator? = null
    private val autoDismissRunnable = Runnable { finishSmoothly(stopAudio = false) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            km?.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            )
        }

        val title = intent.getStringExtra("title") ?: "Pengingat Salat"
        val body = intent.getStringExtra("body") ?: "Waktu salat sebentar lagi tiba, yuk bersiap"
        val prayerTimeText = intent.getStringExtra("prayerTimeText") ?: ""

        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.argb(110, 8, 22, 17))
            setOnClickListener { finishSmoothly() }
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            val padH = dp(20)
            val padV = dp(16)
            setPadding(padH, padV, padH, padV)
            elevation = dp(16).toFloat()
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(28).toFloat()
                setColor(Color.argb(242, 16, 44, 34))
                setStroke(dp(1), Color.argb(72, 126, 203, 168))
            }
            setOnClickListener { finishSmoothly() }
        }

        val topRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val dot = View(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#7ECBA8"))
            }
        }
        topRow.addView(dot, LinearLayout.LayoutParams(dp(8), dp(8)).apply {
            marginEnd = dp(8)
        })

        val headerText = TextView(this).apply {
            text = if (prayerTimeText.isNotEmpty()) "$title · $prayerTimeText" else title
            setTextColor(Color.parseColor("#A8E6C9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        }
        topRow.addView(headerText, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))

        val dismissBadge = TextView(this).apply {
            text = "Siap"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            setPadding(dp(12), dp(5), dp(12), dp(5))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(16).toFloat()
                setColor(Color.argb(46, 255, 255, 255))
            }
            setOnClickListener { finishSmoothly() }
        }
        topRow.addView(dismissBadge)

        card.addView(topRow)

        val bodyText = TextView(this).apply {
            text = body
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15.5f)
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
            setLineSpacing(dp(3).toFloat(), 1f)
        }
        card.addView(bodyText, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        ).apply {
            topMargin = dp(8)
        })

        val cardParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            topMargin = dp(48)
            marginStart = dp(18)
            marginEnd = dp(18)
        }

        root.addView(card, cardParams)
        setContentView(root)

        startIosStylePopAnimation(card)
        handler.postDelayed(autoDismissRunnable, 18_000L)
    }

    private fun startIosStylePopAnimation(card: View) {
        card.alpha = 0f
        card.translationY = -dp(44).toFloat()
        card.scaleX = 0.90f
        card.scaleY = 0.90f

        val enter = AnimatorSet().apply {
            playTogether(
                ObjectAnimator.ofFloat(card, View.ALPHA, 0f, 1f),
                ObjectAnimator.ofFloat(card, View.TRANSLATION_Y, -dp(44).toFloat(), 0f),
                ObjectAnimator.ofFloat(card, View.SCALE_X, 0.90f, 1f),
                ObjectAnimator.ofFloat(card, View.SCALE_Y, 0.90f, 1f),
            )
            duration = 420L
            interpolator = OvershootInterpolator(1.2f)
        }
        enter.start()

        handler.postDelayed({
            if (isFinishing) return@postDelayed
            floatAnimator = ObjectAnimator.ofFloat(card, View.TRANSLATION_Y, 0f, dp(5).toFloat()).apply {
                duration = 1500L
                repeatMode = ValueAnimator.REVERSE
                repeatCount = ValueAnimator.INFINITE
                interpolator = AccelerateDecelerateInterpolator()
                start()
            }
            pulseXAnimator = ObjectAnimator.ofFloat(card, View.SCALE_X, 1f, 1.016f).apply {
                duration = 1500L
                repeatMode = ValueAnimator.REVERSE
                repeatCount = ValueAnimator.INFINITE
                interpolator = AccelerateDecelerateInterpolator()
                start()
            }
            pulseYAnimator = ObjectAnimator.ofFloat(card, View.SCALE_Y, 1f, 1.016f).apply {
                duration = 1500L
                repeatMode = ValueAnimator.REVERSE
                repeatCount = ValueAnimator.INFINITE
                interpolator = AccelerateDecelerateInterpolator()
                start()
            }
        }, 430L)
    }

    private fun finishSmoothly(stopAudio: Boolean = true) {
        handler.removeCallbacks(autoDismissRunnable)
        floatAnimator?.cancel()
        pulseXAnimator?.cancel()
        pulseYAnimator?.cancel()
        if (stopAudio) {
            PrayerSoundPlayer.stop()
        }
        PrayerAlarmReceiver.cancelVibration(applicationContext)
        finish()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overrideActivityTransition(OVERRIDE_TRANSITION_CLOSE, 0, android.R.anim.fade_out)
        } else {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, android.R.anim.fade_out)
        }
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        floatAnimator?.cancel()
        pulseXAnimator?.cancel()
        pulseYAnimator?.cancel()
        super.onDestroy()
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics,
        ).toInt()
}
