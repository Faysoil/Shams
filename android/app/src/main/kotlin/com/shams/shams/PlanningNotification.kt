package com.shams.shams

import android.content.Context
import org.json.JSONArray
import java.util.Calendar
import java.util.TimeZone

/** Ce que la notification affiche. */
data class Question(
    val hookCourt: String,
    val accroche: String,
    val reference: String,
    val image: String,
)

/**
 * Lit la question du moment, dans l'ordre choisi par l'app.
 *
 * L'app décide de l'ordre (lib/planning.dart) et l'enregistre ici. Les créneaux
 * doivent être calculés exactement comme dans l'app : toutes les 3 heures,
 * de 6 h à 21 h.
 */
object PlanningNotification {
    private const val PREFS = "shams_widget"
    private const val ORDRE = "ordre"
    private const val DEPART = "depart"
    private const val JOUR = 86_400_000L
    private const val PAR_JOUR = 6

    fun enregistrer(contexte: Context, ordre: List<Int>, depart: Int) {
        contexte.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(ORDRE, ordre.joinToString(","))
            .putInt(DEPART, depart)
            .apply()
    }

    fun creneau(t: Long): Int {
        val c = Calendar.getInstance().apply { timeInMillis = t }
        val minuit = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            clear()
            set(c[Calendar.YEAR], c[Calendar.MONTH], c[Calendar.DAY_OF_MONTH])
        }.timeInMillis
        val heure = c[Calendar.HOUR_OF_DAY]
        // Avant 6 h, on est encore dans le créneau de 21 h de la veille.
        return (minuit / JOUR).toInt() * PAR_JOUR + if (heure < 6) -1 else (heure - 6) / 3
    }

    fun debutCreneau(n: Int): Long {
        val jour = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            timeInMillis = (n / PAR_JOUR) * JOUR
        }
        return Calendar.getInstance().apply {
            clear()
            set(
                jour[Calendar.YEAR], jour[Calendar.MONTH], jour[Calendar.DAY_OF_MONTH],
                6 + (n % PAR_JOUR) * 3, 0,
            )
        }.timeInMillis
    }

    /** `null` tant que l'app n'a jamais été ouverte. */
    fun question(contexte: Context, maintenant: Long): Question? {
        val prefs = contexte.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val ordre = prefs.getString(ORDRE, null)?.split(",")?.mapNotNull { it.toIntOrNull() }
        if (ordre.isNullOrEmpty()) return null
        val position = maxOf(0, creneau(maintenant) - prefs.getInt(DEPART, 0))
        val id = ordre[position % ordre.size]

        val hooks = JSONArray(
            contexte.assets.open("flutter_assets/assets/Hook.json")
                .bufferedReader().use { it.readText() },
        )
        val h = (0 until hooks.length()).map(hooks::getJSONObject)
            .let { tous -> tous.find { it.getInt("id") == id } ?: tous[position % tous.size] }
        return Question(
            hookCourt = h.getString("hook_court"),
            accroche = h.getString("accroche"),
            reference = "${h.getString("sourate")} · v. ${h.getString("versets").replace('-', '–')}",
            image = h.optString("image", "mosquee"),
        )
    }
}
