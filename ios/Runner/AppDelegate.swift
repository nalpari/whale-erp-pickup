import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    clearLoginOfDeletedApp(application)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Keychain 은 앱을 삭제해도 유지된다. 다시 설치했을 때 앞 회원으로 로그인되지 않게 설치 뒤 첫 실행에서 삭제한다.
  /// UserDefaults 는 앱과 함께 삭제되므로 표시가 없으면 첫 실행이다.
  private func clearLoginOfDeletedApp(_ application: UIApplication) {
    // 기기를 켠 뒤 잠금을 풀기 전에는 표시를 읽지 못해 첫 실행으로 보일 수 있다.
    guard application.isProtectedDataAvailable else { return }
    let key = "hasLaunched"
    guard !UserDefaults.standard.bool(forKey: key) else { return }
    let status = SecItemDelete([
      kSecClass: kSecClassGenericPassword,
      // flutter_secure_storage 의 기본 서비스 이름
      kSecAttrService: "flutter_secure_storage_service",
    ] as CFDictionary)
    if status == errSecSuccess || status == errSecItemNotFound {
      UserDefaults.standard.set(true, forKey: key)
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
