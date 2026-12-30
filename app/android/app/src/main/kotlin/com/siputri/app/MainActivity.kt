package com.siputri.app

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pemantauKoneksi: PemantauKoneksi? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Kanal kecil untuk halaman Bantuan: membuka "Info aplikasi"
        // SIPUTRI di Setelan HP, tempat pengaturan baterai dan izin berada.
        // Dibuat sendiri karena paket yang terpasang hanya bisa membuka
        // setelan notifikasi.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.siputri.app/setelan")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "bukaInfoAplikasi" -> result.success(bukaInfoAplikasi())
                    else -> result.notImplemented()
                }
            }

        // Kabar koneksi ada atau hilang, untuk sinkron otomatis.
        pemantauKoneksi = PemantauKoneksi(applicationContext).also {
            EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.siputri.app/koneksi")
                .setStreamHandler(it)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        pemantauKoneksi?.berhenti()
        pemantauKoneksi = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** Mengembalikan false bila HP tidak punya halaman Info aplikasi. */
    private fun bukaInfoAplikasi(): Boolean {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
        )
        return try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }
}
