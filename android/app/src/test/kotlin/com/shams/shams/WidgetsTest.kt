package com.shams.shams

import android.app.AlarmManager
import android.app.Application
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.View
import android.widget.FrameLayout
import android.widget.TextView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.File
import java.util.Calendar
import java.util.TimeZone

@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(application = Application::class, sdk = [35], qualifiers = "fr-w411dp-h891dp-420dpi")
class WidgetsTest {
    private val contexte: Context get() = RuntimeEnvironment.getApplication()

    private fun heure(j: Int, h: Int, m: Int = 0) = Calendar.getInstance().apply {
        clear()
        set(2026, Calendar.DECEMBER, j, h, m)
    }.timeInMillis

    @Before
    fun fuseau() = TimeZone.setDefault(TimeZone.getTimeZone("Europe/Paris"))

    /** Mêmes valeurs que dans test/planning_test.dart. */
    @Test
    fun `mêmes créneaux que l'app`() {
        assertEquals(62437, PlanningWidget.creneau(heure(25, 14, 27)))
        assertEquals(62435, PlanningWidget.creneau(heure(25, 5, 59)))
        assertEquals(heure(24, 22), PlanningWidget.debutCreneau(62435))
        assertEquals(heure(25, 6), PlanningWidget.debutCreneau(62436))
        assertEquals(heure(25, 14), PlanningWidget.debutCreneau(62437))
    }

    @Test
    fun `la question suit l'ordre de l'app`() {
        assertEquals(null, PlanningWidget.question(contexte, heure(25, 14)))
        PlanningWidget.enregistrer(contexte, listOf(2, 1, 3), 62437)
        fun ref(t: Long) = PlanningWidget.question(contexte, t)!!.reference
        assertEquals("Quraych · v. 1–4", ref(heure(25, 14)))
        assertEquals("Quraych · v. 1–4", ref(heure(25, 21, 59)))
        assertEquals("Al-Kahf · v. 9–26", ref(heure(25, 22)))
        assertEquals("Al-Fil · v. 1–5", ref(heure(26, 6)))
        assertEquals("Quraych · v. 1–4", ref(heure(26, 14)))
        assertEquals("Quraych · v. 1–4", ref(heure(20, 14)))
    }

    /** Les images sont écrites dans build/apercus pour être regardées. */
    @Test
    fun `aucun texte coupé, à toutes les tailles`() {
        val dossier = File("../../build/apercus").apply { mkdirs() }
        val tailles = mapOf(
            "riche" to listOf(372 to 200, 372 to 130, 280 to 140),
            "compact" to listOf(372 to 90, 372 to 72, 280 to 70),
            "discret" to listOf(372 to 130, 280 to 110),
        )
        for (i in 1..3) {
            PlanningWidget.enregistrer(contexte, listOf(i), 62437)
            for ((nom, dims) in tailles) for ((l, h) in dims) {
                val v = WidgetShams.tous.getValue(nom).vue(contexte, heure(25, 14))
                    .apply(contexte, FrameLayout(contexte))
                val d = contexte.resources.displayMetrics.density
                val (lp, hp) = (l * d).toInt() to (h * d).toInt()
                repeat(2) {
                    v.measure(
                        View.MeasureSpec.makeMeasureSpec(lp, View.MeasureSpec.EXACTLY),
                        View.MeasureSpec.makeMeasureSpec(hp, View.MeasureSpec.EXACTLY),
                    )
                    v.layout(0, 0, lp, hp)
                }
                val image = Bitmap.createBitmap(lp, hp, Bitmap.Config.ARGB_8888)
                v.draw(Canvas(image))
                File(dossier, "$nom-$i-${l}x$h.png").outputStream()
                    .use { image.compress(Bitmap.CompressFormat.PNG, 100, it) }

                val q = v.findViewById<TextView>(R.id.question)
                val lignes = q.layout
                val nomCas = "$nom $i ${l}x$h"
                assertEquals(nomCas, 0, lignes.getEllipsisCount(lignes.lineCount - 1))
                assertTrue(nomCas, lignes.height <= q.height)
                val reference = v.findViewById<TextView>(R.id.reference)
                assertTrue(nomCas, basDans(v, reference) <= hp && basDans(v, reference) - reference.height >= 0)
                assertTrue(nomCas, v.hasOnClickListeners())
            }
        }
    }

    private fun basDans(racine: View, v: View): Int {
        var y = v.bottom
        var p = v.parent as View
        while (p !== racine) {
            y += p.top
            p = p.parent as View
        }
        return y
    }

    @Test
    fun `seul un appui sur le widget ouvre la réponse`() {
        val appui = Intent(MainActivity.OUVRIR_QUESTION)
        assertTrue(MainActivity.ouvertParWidget(appui))
        assertFalse(MainActivity.ouvertParWidget(Intent(Intent.ACTION_MAIN)))
        appui.addFlags(Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY)
        assertFalse(MainActivity.ouvertParWidget(appui))
    }

    @Test
    fun `le widget programme le prochain changement`() {
        val gestionnaire = org.robolectric.Shadows.shadowOf(
            android.appwidget.AppWidgetManager.getInstance(contexte),
        )
        gestionnaire.createWidget(WidgetCompact::class.java, R.layout.widget_compact)
        val alarme = org.robolectric.Shadows.shadowOf(
            contexte.getSystemService(AlarmManager::class.java),
        ).peekNextScheduledAlarm()!!
        val suivant = PlanningWidget.creneau(System.currentTimeMillis()) + 1
        assertEquals(PlanningWidget.debutCreneau(suivant) + 1000, alarme.triggerAtMs)
    }
}
