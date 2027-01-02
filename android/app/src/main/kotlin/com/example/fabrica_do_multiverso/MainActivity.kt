package com.example.fabrica_do_multiverso

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Abre e grava as fichas .mnd. O lado Dart fica em lib/script/arquivo_externo.dart.
 */
class MainActivity : FlutterActivity() {
    private var canal: MethodChannel? = null

    // Arquivo que o sistema pediu para abrir e o Dart ainda não leu
    private var pendente: Uri? = null

    // Gravação à espera do local escolhido pelo usuário
    private var bytesSalvar: ByteArray? = null
    private var respostaSalvar: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Recriada ou reaberta pelos recentes, a tela recebe de novo o intent
        // antigo: não é um novo pedido de abertura
        val historico = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !historico) pendente = arquivoDe(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val arquivo = arquivoDe(intent) ?: return
        pendente = arquivo
        canal?.invokeMethod("chegou", null)
    }

    private fun arquivoDe(intent: Intent): Uri? =
        if (intent.action == Intent.ACTION_VIEW) intent.data else null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, "fabrica_do_multiverso/arquivo"
        ).apply {
            setMethodCallHandler { chamada, resposta ->
                when (chamada.method) {
                    "pegar" -> pegar(resposta)
                    "salvar" -> salvar(
                        chamada.argument<String>("nome")!!,
                        chamada.argument<ByteArray>("bytes")!!,
                        resposta
                    )
                    else -> resposta.notImplemented()
                }
            }
        }
    }

    private fun pegar(resposta: MethodChannel.Result) {
        val arquivo = pendente
        pendente = null
        if (arquivo == null) {
            resposta.success(null)
            return
        }
        // Fora da thread da tela: o arquivo pode vir da nuvem
        thread {
            try {
                val bytes = contentResolver.openInputStream(arquivo)!!.use { it.readBytes() }
                runOnUiThread { resposta.success(bytes) }
            } catch (e: Exception) {
                runOnUiThread { resposta.error("leitura", e.message, null) }
            }
        }
    }

    private fun salvar(nome: String, bytes: ByteArray, resposta: MethodChannel.Result) {
        if (respostaSalvar != null) {
            resposta.error("ocupado", "Já existe uma gravação em andamento", null)
            return
        }
        // octet-stream: com um tipo conhecido o Android mudaria a extensão
        val pedido = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/octet-stream")
            .putExtra(Intent.EXTRA_TITLE, nome)
        bytesSalvar = bytes
        respostaSalvar = resposta
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(pedido, PEDIDO_SALVAR)
        } catch (e: Exception) {
            bytesSalvar = null
            respostaSalvar = null
            resposta.error("gravacao", e.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PEDIDO_SALVAR) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val resposta = respostaSalvar
        val bytes = bytesSalvar
        respostaSalvar = null
        bytesSalvar = null

        val destino = data?.data
        if (resultCode != Activity.RESULT_OK || destino == null || bytes == null) {
            resposta?.success(null) // cancelado
            return
        }
        thread {
            try {
                contentResolver.openOutputStream(destino, "wt")!!.use { it.write(bytes) }
                runOnUiThread { resposta?.success(null) }
            } catch (e: Exception) {
                runOnUiThread { resposta?.error("gravacao", e.message, null) }
            }
        }
    }

    private companion object {
        const val PEDIDO_SALVAR = 7301
    }
}
