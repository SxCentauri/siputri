package com.siputri.app

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * Mengabari Flutter saat HP mendapat atau kehilangan koneksi, tanpa
 * paket tambahan. Yang dikirim hanya true atau false. Mendengarkan hanya
 * selama aplikasi hidup; tidak membangunkan aplikasi yang tertutup.
 */
class PemantauKoneksi(konteks: Context) : EventChannel.StreamHandler {
    private val pengelola =
        konteks.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val utasUtama = Handler(Looper.getMainLooper())
    private var pendengar: ConnectivityManager.NetworkCallback? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        berhenti()
        val baru = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = kabari(true)

            override fun onLost(network: Network) = kabari(false)

            // Android memanggil dari utas lain, sedangkan Flutter hanya
            // menerima kabar dari utas utama.
            private fun kabari(ada: Boolean) {
                utasUtama.post { if (pendengar === this) events.success(ada) }
            }
        }
        try {
            // Keadaan awal dikirim dulu: Android tidak memanggil apa pun bila
            // aplikasi dibuka saat tidak ada koneksi.
            events.success(pengelola.activeNetwork != null)
            pengelola.registerDefaultNetworkCallback(baru)
            pendengar = baru
        } catch (e: RuntimeException) {
            // Sebagian HP menolak pendaftaran. Aplikasi tetap mengirim lewat
            // pengulangan berjeda dan saat dibuka kembali.
            pendengar = null
        }
    }

    override fun onCancel(arguments: Any?) = berhenti()

    fun berhenti() {
        val lama = pendengar ?: return
        pendengar = null
        try {
            pengelola.unregisterNetworkCallback(lama)
        } catch (e: RuntimeException) {
            // Sudah tidak terdaftar.
        }
    }
}
