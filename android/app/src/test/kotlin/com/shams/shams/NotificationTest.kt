package com.shams.shams

import android.app.AlarmManager
import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.View
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.File

@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(application = Application::class, sdk = [35], qualifiers = "fr-w411dp-h891dp-420dpi")
class NotificationTest {
    private val contexte: Context get() = RuntimeEnvironment.getApplication()
    private val gestionnaire get() = contexte.getSystemService(NotificationManager::class.java)
    private val alarmes get() = shadowOf(contexte.getSystemService(AlarmManager::class.java))
    private val affichee: Notification? get() = shadowOf(gestionnaire).getNotification(1)
    private val creneau get() = PlanningWidget.creneau(System.currentTimeMillis())

    private fun texte(cle: String) = affichee!!.extras.getCharSequence(cle)?.toString()

    @Test
    fun `les 3 modèles`() {
        for (id in 1..3) {
            PlanningWidget.enregistrer(contexte, listOf(id), creneau)
            NotificationShams.activer(contexte, "minimaliste")
            assertTrue(texte(Notification.EXTRA_TITLE)!!.endsWith("?"))
            assertNull(texte(Notification.EXTRA_TEXT))
            assertEquals(Notification.VISIBILITY_PUBLIC, affichee!!.visibility)
            assertTrue(affichee!!.flags and Notification.FLAG_ONGOING_EVENT != 0)

            NotificationShams.activer(contexte, "classique")
            assertTrue(texte(Notification.EXTRA_TEXT)!!.contains("· v."))
            assertNull(texte(Notification.EXTRA_SUMMARY_TEXT))

            NotificationShams.activer(contexte, "illustree")
            assertNotNull(texte(Notification.EXTRA_SUMMARY_TEXT))
            @Suppress("DEPRECATION")
            val image = affichee!!.extras.getParcelable<Bitmap>(Notification.EXTRA_PICTURE)!!
            assertEquals(2.0, image.width.toDouble() / image.height, 0.01)
            assertEquals(1, shadowOf(gestionnaire).size())
        }
    }

    @Test
    fun `change au créneau suivant et revient après un redémarrage`() {
        PlanningWidget.enregistrer(contexte, listOf(1, 2), creneau - 1)
        NotificationShams.afficher(contexte)
        assertNull(affichee)
        NotificationShams.activer(contexte, "classique")
        assertEquals("Quraych · v. 1–4", texte(Notification.EXTRA_TEXT))
        assertEquals(PlanningWidget.debutCreneau(creneau + 1) + 1000, alarmes.peekNextScheduledAlarm()!!.triggerAtMs)

        gestionnaire.cancelAll()
        NotificationShams().onReceive(contexte, Intent(Intent.ACTION_BOOT_COMPLETED))
        assertNotNull(affichee)

        NotificationShams.desactiver(contexte)
        assertNull(affichee)
        assertNull(alarmes.peekNextScheduledAlarm())
        assertNull(NotificationShams.modele(contexte))
        shadowOf(gestionnaire).setNotificationsEnabled(false)
        assertFalse(NotificationShams.autorisee(contexte))
    }

    /** Rendu d'Android d'origine, écrit dans build/apercus. Xiaomi a son propre style. */
    @Test
    fun `rendu`() {
        val dossier = File("../../build/apercus").apply { mkdirs() }
        PlanningWidget.enregistrer(contexte, listOf(1), creneau)
        for (m in listOf("minimaliste", "classique", "illustree")) {
            NotificationShams.activer(contexte, m)
            val b = Notification.Builder.recoverBuilder(contexte, affichee)
            @Suppress("DEPRECATION")
            val vues = mapOf("plie" to b.createContentView(), "ouvert" to b.createBigContentView())
            for ((nom, vue) in vues) {
                val v = vue?.apply(contexte, FrameLayout(contexte)) ?: continue
                v.measure(
                    View.MeasureSpec.makeMeasureSpec(1000, View.MeasureSpec.EXACTLY),
                    View.MeasureSpec.makeMeasureSpec(1200, View.MeasureSpec.AT_MOST),
                )
                v.layout(0, 0, v.measuredWidth, v.measuredHeight)
                val image = Bitmap.createBitmap(v.width, v.height, Bitmap.Config.ARGB_8888)
                v.draw(Canvas(image).apply { drawColor(0xFFF1ECEF.toInt()) })
                File(dossier, "notif-$m-$nom.png").outputStream()
                    .use { image.compress(Bitmap.CompressFormat.PNG, 100, it) }
            }
        }
    }
}
