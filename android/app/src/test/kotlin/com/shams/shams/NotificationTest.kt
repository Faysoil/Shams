package com.shams.shams

import android.app.AlarmManager
import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Looper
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
import org.robolectric.shadows.ShadowAlarmManager
import java.io.File
import java.util.Calendar

@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(application = Application::class, sdk = [35], qualifiers = "fr-w411dp-h891dp-420dpi")
class NotificationTest {
    private val contexte: Context get() = RuntimeEnvironment.getApplication()
    private val gestionnaire get() = contexte.getSystemService(NotificationManager::class.java)
    private val alarmes get() = shadowOf(contexte.getSystemService(AlarmManager::class.java))
    private val affichee: Notification? get() = shadowOf(gestionnaire).getNotification(1)
    private val creneau get() = PlanningNotification.creneau(System.currentTimeMillis())

    private fun texte(cle: String) = affichee!!.extras.getCharSequence(cle)?.toString()

    /** Mêmes valeurs que dans test/planning_test.dart. */
    @Test
    fun `mêmes créneaux que l'app`() {
        fun heure(j: Int, h: Int, m: Int = 0) = Calendar.getInstance().apply {
            clear()
            set(2026, Calendar.DECEMBER, j, h, m)
        }.timeInMillis
        assertEquals(124874, PlanningNotification.creneau(heure(25, 14, 27)))
        assertEquals(124871, PlanningNotification.creneau(heure(25, 5, 59)))
        assertEquals(heure(24, 21), PlanningNotification.debutCreneau(124871))
        assertEquals(heure(25, 6), PlanningNotification.debutCreneau(124872))
        assertEquals(heure(25, 12), PlanningNotification.debutCreneau(124874))
    }

    @Test
    fun `seul un appui sur la notification ouvre la réponse`() {
        val appui = Intent(MainActivity.OUVRIR_QUESTION)
        assertTrue(MainActivity.ouvertParNotification(appui))
        assertFalse(MainActivity.ouvertParNotification(Intent(Intent.ACTION_MAIN)))
        appui.addFlags(Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY)
        assertFalse(MainActivity.ouvertParNotification(appui))
    }

    @Test
    fun `les 3 modèles`() {
        for (id in 1..3) {
            PlanningNotification.enregistrer(contexte, listOf(id), creneau)
            NotificationShams.activer(contexte, "minimaliste")
            assertTrue(texte(Notification.EXTRA_TITLE)!!.endsWith("?"))
            assertNull(texte(Notification.EXTRA_TEXT))
            assertEquals(Notification.VISIBILITY_PUBLIC, affichee!!.visibility)
            assertTrue(affichee!!.flags and Notification.FLAG_ONGOING_EVENT != 0)
            assertTrue(affichee!!.flags and Notification.FLAG_NO_CLEAR != 0)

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
        PlanningNotification.enregistrer(contexte, listOf(1, 2), creneau - 1)
        NotificationShams.afficher(contexte)
        assertNull(affichee)
        NotificationShams.activer(contexte, "classique")
        assertEquals("Quraych · v. 1–4", texte(Notification.EXTRA_TEXT))
        assertEquals(PlanningNotification.debutCreneau(creneau + 1) + 1000, alarmes.peekNextScheduledAlarm()!!.triggerAtMs)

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

    @Test
    fun `disparaît une fois la réponse vue, jusqu'à la question suivante`() {
        PlanningNotification.enregistrer(contexte, listOf(1, 2), creneau)
        NotificationShams.activer(contexte, "classique")
        assertNotNull(affichee)

        NotificationShams.reponseVue(contexte, creneau)
        assertNull(affichee)
        assertEquals(PlanningNotification.debutCreneau(creneau + 1) + 1000, alarmes.peekNextScheduledAlarm()!!.triggerAtMs)

        // Ni un redémarrage ni l'ouverture de l'app ne la remettent.
        NotificationShams().onReceive(contexte, Intent(Intent.ACTION_BOOT_COMPLETED))
        NotificationShams.afficher(contexte)
        assertNull(affichee)
        assertEquals("classique", NotificationShams.modele(contexte))

        // La réponse vue était celle d'avant : la nouvelle question s'affiche.
        NotificationShams.reponseVue(contexte, creneau - 1)
        assertNotNull(affichee)

        // Choisir un modèle remet la question.
        NotificationShams.reponseVue(contexte, creneau)
        NotificationShams.activer(contexte, "minimaliste")
        assertNotNull(affichee)
    }

    @Test
    fun `à l'heure pile seulement si le téléphone l'autorise`() {
        PlanningNotification.enregistrer(contexte, listOf(1, 2), creneau)
        ShadowAlarmManager.setCanScheduleExactAlarms(false)
        NotificationShams.activer(contexte, "classique")
        val approx = alarmes.peekNextScheduledAlarm()!!
        assertTrue(approx.isAllowWhileIdle)
        assertTrue(approx.windowLengthMs != 0L)

        ShadowAlarmManager.setCanScheduleExactAlarms(true)
        NotificationShams.programmer(contexte)
        val exacte = alarmes.peekNextScheduledAlarm()!!
        assertEquals(1, alarmes.scheduledAlarms.size)
        assertEquals(approx.triggerAtMs, exacte.triggerAtMs)
        assertTrue(exacte.isAllowWhileIdle)
        assertEquals(0L, exacte.windowLengthMs)
    }

    /** Ce que fait Android quand on balaie la notification ou qu'on efface tout. */
    private fun balayer(n: Notification) {
        gestionnaire.cancelAll()
        n.deleteIntent.send()
        shadowOf(Looper.getMainLooper()).idle()
    }

    @Test
    fun `revient aussitôt si on la balaie, sauf si elle n'a plus lieu d'être`() {
        PlanningNotification.enregistrer(contexte, listOf(1, 2), creneau)
        NotificationShams.activer(contexte, "classique")
        val n = affichee!!
        balayer(n)
        assertNotNull(affichee)

        NotificationShams.reponseVue(contexte, creneau)
        balayer(n)
        assertNull(affichee)

        NotificationShams.activer(contexte, "classique")
        NotificationShams.desactiver(contexte)
        balayer(n)
        assertNull(affichee)
    }

    /** Rendu d'Android d'origine, écrit dans build/apercus. Xiaomi a son propre style. */
    @Test
    fun `rendu`() {
        val dossier = File("../../build/apercus").apply { mkdirs() }
        PlanningNotification.enregistrer(contexte, listOf(1), creneau)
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
