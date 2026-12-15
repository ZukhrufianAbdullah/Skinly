import 'dart:typed_data';
import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  /// Nama pengguna. Huruf pertamanya dipakai sebagai inisial.
  final String name;

  /// Diameter lingkaran.
  final double size;

  /// Foto dari internet (URL). Opsional.
  final String? photoUrl;

  /// Foto dari memori (misalnya hasil image_picker). Opsional, diutamakan
  /// dibanding [photoUrl].
  final Uint8List? photoBytes;

  /// Warna isi lingkaran saat memakai inisial.
  final Color fillColor;

  /// Warna & tebal garis tepi.
  final Color borderColor;
  final double borderWidth;

  /// Warna & ukuran huruf inisial. Kalau [fontSize] kosong, otomatis
  /// sekitar 42% dari [size].
  final Color initialColor;
  final double? fontSize;

  const UserAvatar({
    super.key,
    required this.name,
    this.size = 42,
    this.photoUrl,
    this.photoBytes,
    this.fillColor = Colors.white,
    this.borderColor = const Color(0xFF5CCBBE),
    this.borderWidth = 2,
    this.initialColor = const Color(0xFF1F9C8F),
    this.fontSize,
  });

  /// Huruf pertama dari nama (huruf besar). Cadangan: "S".
  static String initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'S';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  Widget _initial() {
    return Center(
      child: Text(
        initialOf(name),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: fontSize ?? size * 0.42,
          fontWeight: FontWeight.w700,
          color: initialColor,
          height: 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget? photo;
    if (photoBytes != null && photoBytes!.isNotEmpty) {
      photo = Image.memory(
        photoBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _initial(),
      );
    } else if (photoUrl != null && photoUrl!.trim().isNotEmpty) {
      photo = Image.network(
        photoUrl!.trim(),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _initial(),
        loadingBuilder: (_, child, progress) =>
        progress == null ? child : _initial(),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fillColor,
        border: borderWidth > 0
            ? Border.all(color: borderColor, width: borderWidth)
            : null,
      ),
      child: ClipOval(child: photo ?? _initial()),
    );
  }
}

/// Mengambil link foto dari objek user.
/// Model user tidak terlihat di sini, jadi dicoba beberapa nama field umum.
/// Kalau field di modelmu beda, tambahkan di daftar ini.
String? userPhotoUrl(dynamic user) {
  if (user == null) return null;
  final d = user as dynamic;
  for (final read in <dynamic Function()>[
        () => d.photoUrl,
        () => d.avatarUrl,
        () => d.photo,
        () => d.avatar,
        () => d.profilePicture,
  ]) {
    try {
      final v = read();
      if (v is String && v.trim().isNotEmpty) return v.trim();
    } catch (_) {
      // field tidak ada di model -> coba berikutnya
    }
  }
  return null;
}