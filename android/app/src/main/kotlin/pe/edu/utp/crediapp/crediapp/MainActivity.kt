package pe.edu.utp.crediapp.crediapp

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendiente: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "crediapp/recuperacion")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "mantener" -> asegurarYArrancar(result)
                    "tomar" -> result.success(RecuperacionService.tomar())
                    "soltar" -> {
                        stopService(Intent(this, RecuperacionService::class.java))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun asegurarYArrancar(result: MethodChannel.Result) {
        if (RecuperacionService.listo) {
            result.success("ok")
            return
        }
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            pendiente = result
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 41)
            return
        }
        arrancarYAvisar(result)
    }

    private fun arrancarYAvisar(result: MethodChannel.Result) {
        RecuperacionService.fallo = false
        val intent = Intent(this, RecuperacionService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
        val handler = Handler(Looper.getMainLooper())
        var intentos = 0
        fun revisar() {
            when {
                RecuperacionService.listo -> result.success("ok")
                RecuperacionService.fallo -> result.success("error")
                intentos++ > 30 -> result.success("error")
                else -> handler.postDelayed({ revisar() }, 100)
            }
        }
        revisar()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 41) return
        val result = pendiente ?: return
        pendiente = null
        arrancarYAvisar(result)
    }
}
