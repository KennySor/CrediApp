package pe.edu.utp.crediapp.crediapp

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.Uri
import android.os.Build
import android.os.IBinder
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import kotlin.concurrent.thread

/// Atiende http://localhost:3000 aunque el usuario abra el correo.
/// El motor de Flutter se pausa al pasar a Gmail; este servicio no.
class RecuperacionService : Service() {
    private var v4: ServerSocket? = null
    private var v6: ServerSocket? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            mostrarAviso()
            abrirPuertos()
            listo = true
            fallo = false
        } catch (_: Exception) {
            fallo = true
            listo = false
            stopSelf()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        listo = false
        try {
            v4?.close()
        } catch (_: Exception) {}
        try {
            v6?.close()
        } catch (_: Exception) {}
        v4 = null
        v6 = null
        super.onDestroy()
    }

    private fun mostrarAviso() {
        val canal = "crediapp_recuperacion"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            if (manager.getNotificationChannel(canal) == null) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        canal,
                        "Recuperar contraseña",
                        NotificationManager.IMPORTANCE_DEFAULT,
                    ).apply {
                        description = "CrediAPP espera el enlace del correo"
                    },
                )
            }
        }
        val abrir = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val base = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, canal)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val aviso = base
            .setContentTitle("CrediAPP espera el correo")
            .setContentText("Abre el mensaje y pulsa el botón. Luego elige Abrir CrediAPP.")
            .setSmallIcon(android.R.drawable.ic_dialog_email)
            .setOngoing(true)
            .setContentIntent(abrir)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(41, aviso, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(41, aviso)
        }
    }

    private fun abrirPuertos() {
        if (v4 != null) return
        v4 = escuchar(InetAddress.getByName("127.0.0.1"))
        try {
            v6 = escuchar(InetAddress.getByName("::1"))
        } catch (_: Exception) {}
    }

    private fun escuchar(direccion: InetAddress): ServerSocket {
        val server = ServerSocket()
        server.reuseAddress = true
        server.bind(InetSocketAddress(direccion, 3000))
        thread(name = if (direccion is Inet4Address) "recuperacion-v4" else "recuperacion-v6") {
            while (!server.isClosed) {
                try {
                    val cliente = server.accept()
                    thread { atender(cliente) }
                } catch (_: Exception) {
                    break
                }
            }
        }
        return server
    }

    private fun atender(socket: Socket) {
        socket.soTimeout = 8000
        try {
            val reader = BufferedReader(InputStreamReader(socket.getInputStream(), Charsets.UTF_8))
            val linea = reader.readLine() ?: return
            val partes = linea.split(" ")
            val metodo = partes.getOrNull(0) ?: ""
            val ruta = partes.getOrNull(1)?.substringBefore("?") ?: "/"
            var largo = 0
            while (true) {
                val header = reader.readLine() ?: break
                if (header.isEmpty()) break
                if (header.lowercase().startsWith("content-length:")) {
                    largo = header.substringAfter(":").trim().toIntOrNull() ?: 0
                }
            }
            val cuerpo = if (largo > 0) {
                val chars = CharArray(largo)
                var leidos = 0
                while (leidos < largo) {
                    val n = reader.read(chars, leidos, largo - leidos)
                    if (n < 0) break
                    leidos += n
                }
                String(chars, 0, leidos)
            } else {
                ""
            }
            if (metodo == "POST" && ruta == "/sesion") {
                if (guardar(cuerpo)) responder(socket, "204 No Content", "")
                else responder(socket, "400 Bad Request", "")
            } else {
                responder(socket, "200 OK", PAGINA, "text/html; charset=utf-8")
            }
        } catch (_: Exception) {
        } finally {
            try {
                socket.close()
            } catch (_: Exception) {}
        }
    }

    private fun guardar(cuerpo: String): Boolean {
        val json = try {
            JSONObject(cuerpo)
        } catch (_: Exception) {
            return false
        }
        val refresh = json.optString("refresh_token")
        if (refresh.isEmpty()) return false
        refreshToken = refresh
        accessToken = json.optString("access_token")
        val abrir = Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("crediapp://recuperar")
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
        }
        try {
            startActivity(abrir)
        } catch (_: Exception) {}
        return true
    }

    private fun responder(socket: Socket, status: String, body: String, tipo: String = "text/plain; charset=utf-8") {
        val bytes = body.toByteArray(Charsets.UTF_8)
        val tipoHeader = if (status.startsWith("204")) "" else "Content-Type: $tipo\r\n"
        val header = "HTTP/1.1 $status\r\n${tipoHeader}Content-Length: ${bytes.size}\r\nConnection: close\r\nCache-Control: no-store\r\n\r\n"
        val out = socket.getOutputStream()
        out.write(header.toByteArray(Charsets.US_ASCII))
        if (bytes.isNotEmpty()) out.write(bytes)
        out.flush()
    }

    companion object {
        @Volatile var listo: Boolean = false
        @Volatile var fallo: Boolean = false
        @Volatile private var refreshToken: String? = null
        @Volatile private var accessToken: String? = null

        fun tomar(): Map<String, String>? {
            val refresh = refreshToken
            val access = accessToken
            refreshToken = null
            accessToken = null
            if (refresh.isNullOrEmpty()) return null
            return mapOf("refresh_token" to refresh, "access_token" to (access ?: ""))
        }

        private const val PAGINA = """
<!doctype html>
<html lang="es">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CrediAPP</title>
<body style="margin:0;font-family:sans-serif;background:#f6f4f5;color:#1f2937">
  <main style="max-width:420px;margin:48px auto;padding:24px">
    <p id="mensaje" style="font-size:18px;line-height:1.45">Comprobando el enlace…</p>
    <a id="volver" href="crediapp://recuperar" style="display:none;margin-top:24px;background:#8E1D3C;color:#fff;text-decoration:none;padding:16px 18px;border-radius:12px;font-weight:700;text-align:center">Abrir CrediAPP</a>
  </main>
  <script>
    const mensaje = document.getElementById('mensaje');
    const volver = document.getElementById('volver');
    const datos = new URLSearchParams(location.hash.replace(/^#/, ''));
    const refresh = datos.get('refresh_token') || '';
    const access = datos.get('access_token') || '';
    const tipo = datos.get('type') || '';
    function listo() {
      mensaje.textContent = 'Enlace listo. Pulsa el botón de abajo. Si el teléfono pregunta, elige CrediAPP.';
      volver.style.display = 'block';
    }
    if (!refresh || (tipo && tipo !== 'recovery')) {
      mensaje.textContent = 'Este enlace ya se usó o no sirve. Pide otro desde CrediAPP y deja el aviso de la app visible.';
    } else {
      fetch('/sesion', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refresh_token: refresh, access_token: access })
      }).then((respuesta) => {
        if (respuesta.ok) listo();
        else mensaje.textContent = 'No se pudo comprobar el enlace. Pide otro correo desde CrediAPP.';
      }).catch(() => {
        mensaje.textContent = 'No se pudo comprobar el enlace. Vuelve a CrediAPP, pide otro correo y no cierres el aviso.';
      });
    }
  </script>
</body>
</html>
"""
    }
}
