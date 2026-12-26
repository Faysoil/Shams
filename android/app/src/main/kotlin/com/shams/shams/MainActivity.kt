package com.shams.shams

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var canal: MethodChannel? = null

    /** Le modèle choisi, pendant que le téléphone demande l'autorisation. */
    private var enAttente: Pair<String, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shams/widget").apply {
            setMethodCallHandler { appel, reponse ->
                when (appel.method) {
                    "synchroniser" -> {
                        PlanningNotification.enregistrer(
                            applicationContext,
                            appel.argument<List<Int>>("ordre")!!,
                            appel.argument<Int>("depart")!!,
                        )
                        NotificationShams.afficher(applicationContext)
                        reponse.success(null)
                    }
                    "reponseVue" -> {
                        NotificationShams.reponseVue(applicationContext, appel.arguments as Int)
                        reponse.success(null)
                    }
                    "ouvertParNotification" -> reponse.success(ouvertParNotification(intent))
                    "etat" -> reponse.success(
                        mapOf(
                            "modele" to NotificationShams.modele(this@MainActivity)
                                ?.takeIf { NotificationShams.autorisee(this@MainActivity) },
                            "xiaomi" to Build.MANUFACTURER.equals("Xiaomi", ignoreCase = true),
                        ),
                    )
                    "activer" -> activer(appel.arguments as String, reponse)
                    "desactiver" -> {
                        NotificationShams.desactiver(applicationContext)
                        reponse.success(null)
                    }
                    "reglagesNotification" -> {
                        ouvrir(
                            Intent("android.settings.APP_NOTIFICATION_SETTINGS")
                                .putExtra("android.provider.extra.APP_PACKAGE", packageName),
                        )
                        reponse.success(null)
                    }
                    "demarrageAuto" -> {
                        ouvrir(
                            Intent().setComponent(
                                ComponentName(
                                    "com.miui.securitycenter",
                                    "com.miui.permcenter.autostart.AutoStartManagementActivity",
                                ),
                            ),
                        )
                        reponse.success(null)
                    }
                    else -> reponse.notImplemented()
                }
            }
        }
    }

    /** Un appui sur la notification pendant que l'app est déjà ouverte. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == OUVRIR_QUESTION) canal?.invokeMethod("ouvrirQuestion", null)
    }

    /** Répond `false` si les notifications sont refusées. */
    private fun activer(modele: String, reponse: MethodChannel.Result) {
        val demander = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        if (demander) {
            enAttente?.second?.success(false)
            enAttente = modele to reponse
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), DEMANDE)
        } else {
            reponse.success(activerSiAutorisee(modele))
        }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, resultats: IntArray) {
        super.onRequestPermissionsResult(code, permissions, resultats)
        if (code != DEMANDE) return
        enAttente?.let { (modele, reponse) -> reponse.success(activerSiAutorisee(modele)) }
        enAttente = null
    }

    private fun activerSiAutorisee(modele: String): Boolean {
        if (!NotificationShams.autorisee(this)) return false
        NotificationShams.activer(applicationContext, modele)
        return true
    }

    /** Ouvre une page de réglages, ou à défaut la fiche de l'app. */
    private fun ouvrir(page: Intent) {
        val fiche = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
        )
        try {
            startActivity(page)
        } catch (_: ActivityNotFoundException) {
            startActivity(fiche)
        } catch (_: SecurityException) {
            startActivity(fiche)
        }
    }

    companion object {
        /** Rouvrir l'app depuis les apps récentes n'est pas un appui sur la notification. */
        fun ouvertParNotification(intent: Intent) = intent.action == OUVRIR_QUESTION &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0

        const val OUVRIR_QUESTION = "com.shams.shams.OUVRIR_QUESTION"
        private const val DEMANDE = 1
    }
}
