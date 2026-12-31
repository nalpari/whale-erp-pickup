package kr.co.whaleerp.pickup

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.net.URISyntaxException

/** intent:// 가 아닌 결제 앱 주소의 패키지(이니시스 매뉴얼 「앱 웹뷰 연동」). 앱이 없으면 이 패키지로 마켓을 연다. */
private val payAppPackages = mapOf(
    "ispmobile" to "kvp.jjy.MispAndroid320",
    "kftc-bankpay" to "com.kftc.bankpay.android",
    "kakaotalk" to "com.kakao.talk",
    "supertoss" to "viva.republica.toss",
    "naversearchapp" to "com.nhn.android.search",
)

class MainActivity : FlutterActivity() {
    // 진행 중인 위치 요청을 끝내는 함수들. 화면이 끝나면 모두 부른다.
    private val pending = mutableSetOf<() -> Unit>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kr.co.whaleerp.pickup/location")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "legacy" -> result.success(Build.VERSION.SDK_INT <= Build.VERSION_CODES.R)
                    "read" -> readOnce((call.argument<Int>("timeoutMs") ?: 10000).toLong(), result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kr.co.whaleerp.pickup/payapp")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") return@setMethodCallHandler result.notImplemented()
                result.success(openPayApp(call.argument<String>("url") ?: ""))
            }
    }

    /**
     * 결제창이 부른 카드사 · 간편결제 앱 주소(intent:// · ispmobile:// 등)를 연다(이니시스 매뉴얼 「앱 웹뷰 연동」).
     * 앱이 없으면 intent 의 패키지로 마켓을 연다. 못 열면 false.
     * 다른 앱의 내부 화면을 열지 못하게 BROWSABLE 로만 열고 component · selector 는 지운다.
     */
    private fun openPayApp(url: String): Boolean {
        val intent = try {
            if (url.startsWith("intent:")) Intent.parseUri(url, Intent.URI_INTENT_SCHEME)
            else Intent(Intent.ACTION_VIEW, Uri.parse(url))
        } catch (e: URISyntaxException) {
            return false
        }
        intent.addCategory(Intent.CATEGORY_BROWSABLE)
        intent.component = null
        intent.selector = null
        // 결제창이 준 주소가 우리 앱의 파일 · 데이터 권한을 넘기지 못하게 한다.
        intent.flags = intent.flags and (Intent.FLAG_GRANT_READ_URI_PERMISSION or
            Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
            Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
            Intent.FLAG_GRANT_PREFIX_URI_PERMISSION).inv()
        return try {
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            // intent:// 는 패키지를 싣고 오고, ispmobile:// 같은 앱 주소는 이니시스 매뉴얼의 패키지로 마켓을 연다.
            val pkg = intent.`package` ?: payAppPackages[intent.scheme] ?: return false
            try {
                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$pkg")))
                true
            } catch (e: ActivityNotFoundException) {
                false
            }
        }
    }

    override fun onDestroy() {
        pending.toList().forEach { it() }
        super.onDestroy()
    }

    private fun granted(permission: String) =
        checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    /**
     * Android 11 이하용. GPS 와 NETWORK(와이파이 · 기지국) 가운데 켜져 있고 권한이 되는 것에만 청해
     * 먼저 온 값 하나를 준다. 저장된 지난 위치(getLastKnownLocation)는 쓰지 않는다.
     * 값을 받거나 [timeoutMs] 가 지나거나 화면이 끝나면 요청을 모두 해제하고 한 번만 답한다(못 받으면 null).
     */
    private fun readOnce(timeoutMs: Long, result: MethodChannel.Result) {
        val lm = getSystemService(LOCATION_SERVICE) as LocationManager
        val fine = granted(Manifest.permission.ACCESS_FINE_LOCATION)
        val coarse = fine || granted(Manifest.permission.ACCESS_COARSE_LOCATION)
        val providers = listOfNotNull(
            LocationManager.GPS_PROVIDER.takeIf { fine }, // 대략적인 위치만 허용했으면 NETWORK 만
            LocationManager.NETWORK_PROVIDER.takeIf { coarse },
        ).filter { runCatching { lm.isProviderEnabled(it) }.getOrDefault(false) }

        val handler = Handler(Looper.getMainLooper())
        val listeners = mutableListOf<LocationListener>()
        var done = false
        val alive = providers.toMutableSet()
        lateinit var finish: (Location?) -> Unit
        val timeout = Runnable { finish(null) }
        val cancel = { finish(null) }
        finish = { location ->
            if (!done) {
                done = true
                handler.removeCallbacks(timeout)
                listeners.forEach { runCatching { lm.removeUpdates(it) } }
                pending.remove(cancel)
                result.success(location?.let { mapOf("lat" to it.latitude, "lng" to it.longitude) })
            }
        }
        // 한쪽이 꺼지거나 요청이 실패해도 다른 쪽을 기다리고, 둘 다 안 되면 실패로 끝낸다.
        val giveUp = { p: String -> if (alive.remove(p) && alive.isEmpty()) finish(null) }

        // 요청 10초 넘게 전에 잡힌 값은 버린다. 직전 10초 안의 값(막 끝난 와이파이 검색 등)은 받는다.
        // 다 버리면 다음 값이 10초 안에 오지 않아 실내에서 다시 실패할 수 있다. 10초는 androidx 기준과 같다.
        val oldest = SystemClock.elapsedRealtimeNanos() - 10_000_000_000L
        pending.add(cancel)
        handler.postDelayed(timeout, timeoutMs)
        if (providers.isEmpty()) return finish(null)
        for (provider in providers) {
            val listener = object : LocationListener {
                override fun onLocationChanged(location: Location) {
                    if (location.elapsedRealtimeNanos >= oldest) finish(location)
                }
                override fun onProviderDisabled(p: String) = giveUp(p)
                override fun onProviderEnabled(p: String) { if (!done) alive.add(p) } // 다시 켜지면 그쪽도 기다린다
                // Android 10 이하는 이 메서드가 기본 구현 없이 불린다.
                @Deprecated("Android 10 이하 호환")
                override fun onStatusChanged(p: String?, status: Int, extras: Bundle?) {}
            }
            try {
                lm.requestLocationUpdates(provider, 0L, 0f, listener, Looper.getMainLooper())
                listeners.add(listener)
            } catch (e: Exception) { // 권한을 그사이 껐거나 provider 가 없다
                giveUp(provider)
            }
            if (done) return
        }
    }
}
