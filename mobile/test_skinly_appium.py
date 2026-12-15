"""
Skinly - Skrip Testing Otomatis Menggunakan Appium (Android)

Cara menjalankan:
1. Pastikan HP Android (USB Debugging aktif) atau Emulator sudah terhubung (`adb devices`).
2. Pastikan aplikasi Skinly sudah terpasang di HP/Emulator.
3. Terminal 1: jalankan `appium`
4. Terminal 2:
   conda activate skinly
   python mobile/test_skinly_appium.py
"""
import time
import xml.etree.ElementTree as ET
from appium import webdriver
from appium.options.android import UiAutomator2Options


def main():
    # 1. Konfigurasi perangkat Android & aplikasi Skinly
    options = UiAutomator2Options()
    options.platform_name = "Android"
    options.automation_name = "UiAutomator2"
    options.device_name = "Android"
    options.app_package = "com.skinly.skinly"
    options.app_activity = ".MainActivity"
    options.no_reset = True  # Tidak menghapus data/login aplikasi
    options.ignore_hidden_api_policy_error = True  # Lewati error izin di HP Oppo/Realme/Xiaomi/Vivo

    print("Menghubungkan ke Appium Server (http://127.0.0.1:4723)...")
    driver = webdriver.Remote("http://127.0.0.1:4723", options=options)

    try:
        print("Berhasil! Aplikasi Skinly terbuka di perangkat.")
        time.sleep(5)  # Tunggu splash screen selesai

        # 2. Ambil screenshot sebagai bukti testing
        screenshot_path = "appium_screenshot.png"
        driver.save_screenshot(screenshot_path)
        print(f"Screenshot tersimpan di: {screenshot_path}")

        # 3. Tampilkan daftar elemen (tombol/teks) dari snapshot layar (anti StaleElement)
        root = ET.fromstring(driver.page_source)
        print("\nElemen yang terdeteksi di layar saat ini:")
        found = 0
        for node in root.iter():
            desc = (node.attrib.get("content-desc") or "").strip()
            text = (node.attrib.get("text") or "").strip()
            label = desc or text
            if label:
                print(f"  - {label!r}")
                found += 1
        if found == 0:
            print("  (Belum ada elemen teks/content-desc yang terbaca)")

        print("\nTesting Appium dasar selesai dengan sukses!")
    finally:
        driver.quit()


if __name__ == "__main__":
    main()
