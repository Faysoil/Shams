package com.shams.shams

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.os.Build
import java.io.IOException

/**
 * La question sur l'écran verrouillé, sous l'heure.
 *
 * 3 modèles : `minimaliste`, `classique` et `illustree`. La notification reste
 * affichée jusqu'à ce que la réponse soit vue, et revient avec la question suivante.
 */
class NotificationShams : BroadcastReceiver() {
    /** L'heure du changement, un redémarrage, ou un changement d'heure. */
    override fun onReceive(contexte: Context, intent: Intent) {
        if (intent.action == TEST) {
            val modele = modele(contexte) ?: return
            montrer(contexte, modele, PlanningNotification.creneau(System.currentTimeMillis()) + 1)
        } else {
            afficher(contexte)
        }
    }

    companion object {
        private const val PREFS = "shams_notification"
        private const val MODELE = "modele"
        private const val VUE = "vue"
        private const val CANAL = "question"
        private const val NUMERO = 1
        private const val TEST = "com.shams.shams.TEST"

        /** `null` si la notification n'est pas activée. */
        fun modele(contexte: Context): String? = prefs(contexte).getString(MODELE, null)

        fun activer(contexte: Context, modele: String) {
            // Remet la question même si sa réponse est déjà vue : on vient de le demander.
            prefs(contexte).edit().putString(MODELE, modele).remove(VUE).apply()
            afficher(contexte)
        }

        /** Retire la question du créneau `creneau` jusqu'à la suivante. */
        fun reponseVue(contexte: Context, creneau: Int) {
            prefs(contexte).edit().putInt(VUE, creneau).apply()
            afficher(contexte)
        }

        fun desactiver(contexte: Context) {
            prefs(contexte).edit().remove(MODELE).apply()
            gestionnaire(contexte).cancel(NUMERO)
            alarme(contexte).cancel(changement(contexte))
        }

        fun autorisee(contexte: Context): Boolean {
            val g = gestionnaire(contexte)
            if (!g.areNotificationsEnabled()) return false
            return Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                g.getNotificationChannel(CANAL)?.importance != NotificationManager.IMPORTANCE_NONE
        }

        fun afficher(contexte: Context) {
            val modele = modele(contexte) ?: return
            val creneau = PlanningNotification.creneau(System.currentTimeMillis())
            programmer(contexte)
            if (prefs(contexte).getInt(VUE, -1) == creneau) {
                gestionnaire(contexte).cancel(NUMERO)
                return
            }
            montrer(contexte, modele, creneau)
        }

        /** Prévoit la question suivante, si la notification est activée. */
        fun programmer(contexte: Context) {
            if (modele(contexte) == null) return
            val creneau = PlanningNotification.creneau(System.currentTimeMillis())
            reveiller(contexte, PlanningNotification.debutCreneau(creneau + 1) + 1000, changement(contexte))
        }

        /** Montre la question suivante dans [delai] ms, pour vérifier que le téléphone laisse faire. */
        fun tester(contexte: Context, delai: Long) = reveiller(
            contexte,
            System.currentTimeMillis() + delai,
            changement(contexte, TEST),
        )

        /**
         * À l'heure pile si le téléphone l'autorise, donc si l'app est exemptée des
         * économies de batterie. Sinon, Android peut attendre jusqu'à une heure.
         */
        private fun reveiller(contexte: Context, quand: Long, action: PendingIntent) {
            val alarme = alarme(contexte)
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarme.canScheduleExactAlarms()) {
                alarme.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quand, action)
            } else {
                alarme.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quand, action)
            }
        }

        private fun montrer(contexte: Context, modele: String, creneau: Int) {
            val q = PlanningNotification.question(contexte, PlanningNotification.debutCreneau(creneau)) ?: return
            creerCanal(contexte)
            gestionnaire(contexte).notify(NUMERO, construire(contexte, modele, q))
        }

        private fun construire(contexte: Context, modele: String, q: Question): Notification {
            @Suppress("DEPRECATION")
            val n = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(contexte, CANAL)
            } else {
                Notification.Builder(contexte)
            }
            n.setSmallIcon(R.drawable.soleil_blanc)
                .setColor(Color.rgb(148, 72, 26))
                .setContentTitle(q.hookCourt)
                .setShowWhen(false) // Sinon l'heure prend la place de la question.
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setContentIntent(ouvrirReponse(contexte))
            if (modele != "minimaliste") n.setContentText(q.reference)
            if (modele == "illustree") {
                image(contexte, q.image)?.let {
                    n.setStyle(
                        Notification.BigPictureStyle()
                            .bigPicture(it)
                            .setSummaryText("${q.reference}\n${q.accroche}"),
                    )
                }
            }
            return n.build()
        }

        /** Une image de `assets/images`, recadrée deux fois plus large que haute. */
        private fun image(contexte: Context, nom: String): Bitmap? {
            val entiere = try {
                contexte.assets.open("flutter_assets/assets/images/$nom.png")
                    .use(BitmapFactory::decodeStream)
            } catch (_: IOException) {
                null
            } ?: return null
            val largeur = minOf(entiere.width, entiere.height * 2)
            val hauteur = largeur / 2
            val coupee = Bitmap.createBitmap(
                entiere, (entiere.width - largeur) / 2, (entiere.height - hauteur) / 2, largeur, hauteur,
            )
            return Bitmap.createScaledBitmap(coupee, 1024, 512, true)
        }

        /** Sans son ni vibration, mais pas « silencieux », que certains téléphones cachent. */
        private fun creerCanal(contexte: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            gestionnaire(contexte).createNotificationChannel(
                NotificationChannel(CANAL, "Question du moment", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "La question affichée sur l'écran verrouillé."
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                },
            )
        }

        private fun ouvrirReponse(contexte: Context) = PendingIntent.getActivity(
            contexte, 1,
            Intent(contexte, MainActivity::class.java)
                .setAction(MainActivity.OUVRIR_QUESTION)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        private fun changement(contexte: Context, action: String? = null) = PendingIntent.getBroadcast(
            contexte, 0,
            Intent(contexte, NotificationShams::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        private fun prefs(contexte: Context) =
            contexte.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        private fun gestionnaire(contexte: Context) =
            contexte.getSystemService(NotificationManager::class.java)

        private fun alarme(contexte: Context) = contexte.getSystemService(AlarmManager::class.java)
    }
}
