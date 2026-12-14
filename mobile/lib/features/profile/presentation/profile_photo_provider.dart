import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../auth/presentation/auth_controller.dart';

final profilePhotoProvider =
NotifierProvider<ProfilePhotoNotifier, Uint8List?>(ProfilePhotoNotifier.new);

class ProfilePhotoNotifier extends Notifier<Uint8List?> {
  final _picker = ImagePicker();
  String _key = _guestKey;

  @override
  Uint8List? build() {
    // Dibangun ulang saat user berganti (login / logout).
    final user = ref.watch(authControllerProvider).user;
    final key = _keyFor(user);
    _key = key;
    _load(key);
    return null;
  }

  /// Kunci penyimpanan per akun, supaya foto tidak tertukar antar pengguna.
  /// Kalau data user belum ada (belum login / belum termuat), tetap dipakai
  /// kunci umum supaya foto tetap bisa dipilih.
  static const _guestKey = 'profile_photo_guest';

  static String _keyFor(dynamic user) {
    if (user == null) return _guestKey;
    final d = user as dynamic;
    for (final read in <dynamic Function()>[
          () => d.username,
          () => d.email,
          () => d.name,
    ]) {
      try {
        final v = read();
        if (v is String && v.trim().isNotEmpty) {
          return 'profile_photo_${v.trim().toLowerCase()}';
        }
      } catch (_) {}
    }
    return _guestKey;
  }

  Future<void> _load(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final b64 = prefs.getString(key);
      if (b64 != null && b64.isNotEmpty && _key == key) {
        state = base64Decode(b64);
      }
    } catch (_) {
      // Gagal membaca -> tetap tampil inisial.
    }
  }

  /// Pilih foto dari galeri. Mengembalikan true kalau foto berhasil diganti,
  /// false kalau pengguna membatalkan.
  Future<bool> pickFromGallery() => _pick(ImageSource.gallery);

  /// Ambil foto langsung dengan kamera (di web/desktop biasanya membuka
  /// pemilih file atau webcam, tergantung browser).
  Future<bool> pickFromCamera() => _pick(ImageSource.camera);

  Future<bool> _pick(ImageSource source) async {
    final key = _key;

    final file = await _picker.pickImage(
      source: source,
      maxWidth: 512, // dikecilkan supaya hemat penyimpanan
      maxHeight: 512,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file == null) return false;

    final bytes = await file.readAsBytes();
    state = bytes;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, base64Encode(bytes));
    return true;
  }

  /// Hapus foto -> kembali ke inisial.
  Future<void> remove() async {
    final key = _key;
    state = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}