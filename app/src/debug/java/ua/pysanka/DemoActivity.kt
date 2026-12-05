package ua.pysanka

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import dev.patrickgold.florisboard.clipboardManager
import java.util.Locale

/**
 * Debug build only. A plain chat window with invented messages and a text field at the bottom, so the
 * store screenshots show Pysanka in use. Extras: "scene" = "chat" (a word half typed, for suggestions),
 * "note" (a to-do list) or "clip" (also puts a few invented items on the clipboard for its history).
 */
class DemoActivity : Activity() {
    private val uk get() = Locale.getDefault().language == "uk"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val scene = intent.getStringExtra("scene") ?: "chat"
        val night = (resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) == android.content.res.Configuration.UI_MODE_NIGHT_YES
        val page = if (night) Color.rgb(24, 26, 24) else Color.rgb(246, 243, 236)
        val ink = if (night) Color.rgb(232, 230, 222) else Color.rgb(32, 34, 30)
        actionBar?.hide()
        window.statusBarColor = page; window.navigationBarColor = page
        // Dark status-bar icons on the light page
        if (!night) window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR or View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(page); fitsSystemWindows = true }
        root.addView(TextView(this).apply {
            text = if (scene == "note") (if (uk) "Нотатка" else "Note") else (if (uk) "Оксана" else "Oksana")
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f); setTextColor(ink); setPadding(dp(20), dp(18), dp(20), dp(14))
        })
        val list = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(14), dp(4), dp(14), dp(8)); gravity = Gravity.BOTTOM }
        if (scene != "note") for ((mine, msg) in messages()) list.addView(bubble(msg, mine, night))
        root.addView(ScrollView(this).apply { isFillViewport = true; addView(list) }, LinearLayout.LayoutParams(-1, 0, 1f))
        val field = EditText(this).apply {
            setText(text(scene)); setSelection(text.length)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f); setTextColor(ink); setHintTextColor(Color.GRAY)
            background = GradientDrawable().apply { cornerRadius = dp(22).toFloat(); setColor(if (night) Color.rgb(44, 48, 44) else Color.WHITE) }
            setPadding(dp(18), dp(12), dp(18), dp(12))
            if (scene == "note") { minLines = 8; gravity = Gravity.TOP }
        }
        root.addView(field, LinearLayout.LayoutParams(-1, -2).apply { setMargins(dp(12), dp(6), dp(12), dp(10)) })
        setContentView(root)
        field.requestFocus()
        // The keyboard comes up once the window has focus (asked again a little later: the first start is slow)
        for (delay in listOf(600L, 2000L)) field.postDelayed({ field.requestFocus(); getSystemService(InputMethodManager::class.java).showSoftInput(field, 0) }, delay)
        if (scene == "clip") seedClipboard()
    }

    private fun messages(): List<Pair<Boolean, String>> = if (uk) listOf(
        false to "Привіт! У суботу печемо пироги в саду, приходь 🙂",
        true to "Залюбки! О котрій?",
        false to "О сьомій. Візьми щось до чаю, якщо зможеш",
    ) else listOf(
        false to "Hi! We're baking pies in the garden on Saturday, come along 🙂",
        true to "I'd love to! What time?",
        false to "Seven. Bring something for tea if you can",
    )

    private fun text(scene: String) = when (scene) {
        "note" -> if (uk) "Купити до суботи:\n☑ борошно\n☑ вишні\n☐ цукор\n☐ свічки" else "To buy by Saturday:\n☑ flour\n☑ cherries\n☐ sugar\n☐ candles"
        else -> if (uk) "Дякую! Буду о сьомій, принесу пиріг з вишн" else "Thank you! I'll be there at seven and bring a cherry pi"
    }

    /**
     * Invented items for the clipboard history, put there through the keyboard's own history (this window
     * runs in Pysanka's process): the encrypted history opens only with the keyboard (and only on a
     * phone with a screen lock), so it is tried until it is open. The address is pinned, as a template would be; the newest item ends up on top.
     */
    private fun seedClipboard() {
        val pinned = if (uk) "вул. Садова, 12, Біла Церква" else "12 Garden Street, Bila Tserkva"
        val items = if (uk) listOf("Пиріг з вишнями: 300 г борошна, 200 г вишень", "https://example.org/recipes/cherry-pie", "+380 00 123 45 67")
        else listOf("Cherry pie: 300 g flour, 200 g cherries", "https://example.org/recipes/cherry-pie", "+380 00 123 45 67")
        val cm = clipboardManager().value
        val h = Handler(Looper.getMainLooper())
        // Once open: emptied first (the other language's items are not left behind), then filled
        fun fill() { cm.pysankaAddPinned(pinned); cm.pysankaAddToHistory(items) }
        fun attempt(left: Int) {
            if (cm.isHistoryOpen()) { cm.clearFullHistory(); h.postDelayed({ fill() }, 1500L); return }
            if (left > 0) h.postDelayed({ attempt(left - 1) }, 1000L)
        }
        h.postDelayed({ attempt(30) }, 2000L)
    }

    private fun bubble(msg: String, mine: Boolean, night: Boolean): View = TextView(this).apply {
        text = msg; setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        setTextColor(if (night) Color.rgb(232, 230, 222) else Color.rgb(32, 34, 30))
        setPadding(dp(14), dp(10), dp(14), dp(10))
        background = GradientDrawable().apply {
            cornerRadius = dp(18).toFloat()
            setColor(if (mine) (if (night) Color.rgb(52, 74, 60) else Color.rgb(214, 232, 214)) else (if (night) Color.rgb(48, 50, 46) else Color.WHITE))
        }
        layoutParams = LinearLayout.LayoutParams(-2, -2).apply { gravity = if (mine) Gravity.END else Gravity.START; setMargins(if (mine) dp(60) else 0, dp(5), if (mine) 0 else dp(60), dp(5)) }
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
}
