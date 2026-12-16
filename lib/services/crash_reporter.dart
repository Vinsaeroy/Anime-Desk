import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Menampilkan laporan crash dari sesi sebelumnya (native maupun Dart)
/// agar pengguna bisa menyalin dan mengirimkannya ke developer.
class CrashReporter {
  static const _channel = MethodChannel('nimora/crash');
  static final navigatorKey = GlobalKey<NavigatorState>();
  static String? _pendingDartError;

  static void recordDartError(Object error, StackTrace? stack) {
    debugPrint('Error: $error\n$stack');
    _pendingDartError ??= '$error\n\n$stack';
  }

  static Future<String?> takeLastNativeCrash() async {
    try {
      return await _channel.invokeMethod<String>('takeLastCrash');
    } catch (_) {
      return null;
    }
  }

  /// Dipanggil setelah frame pertama.
  static Future<void> showIfAny() async {
    final native = await takeLastNativeCrash();
    final text = native ?? _pendingDartError;
    _pendingDartError = null;
    final ctx = navigatorKey.currentContext;
    if (text == null || ctx == null || !ctx.mounted) return;
    await showDialog<void>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: Text(native != null
            ? 'Aplikasi sempat crash'
            : 'Terjadi kesalahan'),
        content: SingleChildScrollView(
          child: SelectableText(text, style: const TextStyle(fontSize: 11)),
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: text)),
            child: const Text('Salin'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
