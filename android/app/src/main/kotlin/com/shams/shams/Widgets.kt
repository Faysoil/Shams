package com.shams.shams

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class WidgetRiche : WidgetShams(R.layout.widget_riche) {
    override fun texte(q: Question) = q.hook
}

class WidgetCompact : WidgetShams(R.layout.widget_compact) {
    override fun texte(q: Question) = q.hookCourt
}

class WidgetDiscret : WidgetShams(R.layout.widget_discret) {
    override fun texte(q: Question) = q.hook
}

abstract class WidgetShams(private val modele: Int) : AppWidgetProvider() {
    abstract fun texte(q: Question): String

    override fun onReceive(contexte: Context, intent: Intent) {
        super.onReceive(contexte, intent)
        when (intent.action) {
            ACTION_CHANGER,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> actualiser(contexte)
        }
    }

    override fun onUpdate(contexte: Context, gestionnaire: AppWidgetManager, ids: IntArray) =
        actualiser(contexte)

    override fun onDisabled(contexte: Context) = alarme(contexte).cancel(changement(contexte))

    fun actualiser(contexte: Context) {
        val gestionnaire = AppWidgetManager.getInstance(contexte)
        val ids = gestionnaire.getAppWidgetIds(ComponentName(contexte, javaClass))
        if (ids.isEmpty()) return
        val maintenant = System.currentTimeMillis()
        gestionnaire.updateAppWidget(ids, vue(contexte, maintenant))
        // Sans réveiller le téléphone : le changement se fait dès qu'il est actif.
        alarme(contexte).set(
            AlarmManager.RTC,
            PlanningWidget.debutCreneau(PlanningWidget.creneau(maintenant) + 1) + 1000,
            changement(contexte),
        )
    }

    fun vue(contexte: Context, maintenant: Long) =
        RemoteViews(contexte.packageName, modele).apply {
            val q = PlanningWidget.question(contexte, maintenant)
            setTextViewText(R.id.question, q?.let(::texte) ?: contexte.getString(R.string.widget_vide))
            setTextViewText(R.id.reference, q?.reference ?: contexte.getString(R.string.app_name))
            if (modele == R.layout.widget_riche) setTextViewText(R.id.accroche, q?.accroche ?: "")
            setOnClickPendingIntent(
                R.id.fond,
                PendingIntent.getActivity(
                    contexte, 0,
                    Intent(contexte, MainActivity::class.java)
                        .setAction(MainActivity.OUVRIR_QUESTION)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
        }

    private fun alarme(contexte: Context) = contexte.getSystemService(AlarmManager::class.java)

    private fun changement(contexte: Context) = PendingIntent.getBroadcast(
        contexte, 0,
        Intent(contexte, javaClass).setAction(ACTION_CHANGER),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    companion object {
        private const val ACTION_CHANGER = "com.shams.shams.CHANGER_QUESTION"

        val tous = mapOf(
            "riche" to WidgetRiche(),
            "compact" to WidgetCompact(),
            "discret" to WidgetDiscret(),
        )
    }
}
