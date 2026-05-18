package ua.edu.ztu.ztuschedule

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class ZtuWidgetProvider : HomeWidgetProvider() {

    private fun iconRes(key: String?): Int = when (key) {
        "lecture" -> R.drawable.ic_t_lecture
        "practice" -> R.drawable.ic_t_practice
        "lab" -> R.drawable.ic_t_lab
        "seminar" -> R.drawable.ic_t_seminar
        "consult" -> R.drawable.ic_t_consult
        "exam" -> R.drawable.ic_t_exam
        else -> R.drawable.ic_t_event
    }

    private fun rowId(i: Int) = when (i) {
        0 -> R.id.w0_row; 1 -> R.id.w1_row; 2 -> R.id.w2_row
        3 -> R.id.w3_row; else -> R.id.w4_row
    }

    private fun ids(i: Int): IntArray = when (i) {
        0 -> intArrayOf(R.id.w0_state, R.id.w0_title, R.id.w0_sub,
            R.id.w0_start, R.id.w0_end, R.id.w0_pair, R.id.w0_icon)
        1 -> intArrayOf(R.id.w1_state, R.id.w1_title, R.id.w1_sub,
            R.id.w1_start, R.id.w1_end, R.id.w1_pair, R.id.w1_icon)
        2 -> intArrayOf(R.id.w2_state, R.id.w2_title, R.id.w2_sub,
            R.id.w2_start, R.id.w2_end, R.id.w2_pair, R.id.w2_icon)
        3 -> intArrayOf(R.id.w3_state, R.id.w3_title, R.id.w3_sub,
            R.id.w3_start, R.id.w3_end, R.id.w3_pair, R.id.w3_icon)
        else -> intArrayOf(R.id.w4_state, R.id.w4_title, R.id.w4_sub,
            R.id.w4_start, R.id.w4_end, R.id.w4_pair, R.id.w4_icon)
    }

    private fun build(
        context: Context,
        d: SharedPreferences,
        layoutRes: Int
    ): RemoteViews {
        val v = RemoteViews(context.packageName, layoutRes)
        for (i in 0 until 5) {
            val show = d.getString("w${i}_show", "0") == "1"
            v.setViewVisibility(
                rowId(i), if (show) View.VISIBLE else View.GONE)
            if (!show) continue
            val a = ids(i)
            val sId = a[0]; val tId = a[1]; val subId = a[2]
            val stId = a[3]; val enId = a[4]; val pId = a[5]; val icId = a[6]
            val state = d.getString("w${i}_state", "") ?: ""
            v.setTextViewText(sId, state)
            v.setViewVisibility(
                sId, if (state.isEmpty()) View.GONE else View.VISIBLE)
            v.setTextViewText(tId, d.getString("w${i}_title", ""))
            val sub = d.getString("w${i}_sub", "") ?: ""
            v.setTextViewText(subId, sub)
            v.setViewVisibility(
                subId, if (sub.isEmpty()) View.GONE else View.VISIBLE)
            v.setTextViewText(stId, d.getString("w${i}_start", ""))
            v.setTextViewText(enId, d.getString("w${i}_end", ""))
            v.setTextViewText(pId, d.getString("w${i}_pair", ""))
            v.setImageViewResource(icId, iconRes(d.getString("w${i}_icon", "")))
            val accent = d.getString("w${i}_accent", "0") == "1"
            v.setInt(rowId(i), "setBackgroundResource",
                if (accent) R.drawable.widget_row_now
                else R.drawable.widget_row_plain)
        }
        val progress = try {
            d.getInt("w0_progress", 0)
        } catch (e: Throwable) {
            0
        }
        v.setProgressBar(R.id.w0_progress, 100, progress, false)

        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        var fl = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) fl = fl or PendingIntent.FLAG_IMMUTABLE
        v.setOnClickPendingIntent(
            R.id.w_root, PendingIntent.getActivity(context, 0, intent, fl))
        return v
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { id ->
            try {
                val views: RemoteViews =
                    if (Build.VERSION.SDK_INT >= 31) {
                        RemoteViews(
                            mapOf(
                                SizeF(120f, 120f) to build(context, widgetData,
                                    R.layout.schedule_widget_small),
                                SizeF(230f, 120f) to build(context, widgetData,
                                    R.layout.schedule_widget_wide),
                                SizeF(230f, 300f) to build(context, widgetData,
                                    R.layout.schedule_widget_tall)
                            )
                        )
                    } else {
                        build(context, widgetData,
                            R.layout.schedule_widget_wide)
                    }
                appWidgetManager.updateAppWidget(id, views)
            } catch (e: Throwable) {
                val fb = RemoteViews(
                    context.packageName, R.layout.schedule_widget_wide)
                fb.setTextViewText(R.id.w0_title, "Відкрийте застосунок")
                appWidgetManager.updateAppWidget(id, fb)
            }
        }
    }
}
