import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// Langganan Premium (bebas iklan) via Google Play Billing & Apple StoreKit.
class SubscriptionService extends ChangeNotifier {
  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool storeAvailable = false;
  bool loading = true;
  bool purchasing = false;
  String? error;
  List<ProductDetails> products = [];

  bool _premium = false;
  DateTime? _premiumCheckedAt;
  bool get isPremium => _premium;

  /// Pengguna (uid Firebase) – dikirim ke server verifikasi agar status
  /// premium terikat ke akun, bukan hanya perangkat.
  String? uid;

  static const _kPremium = 'premium_active';
  static const _kCheckedAt = 'premium_checked_at';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _premium = prefs.getBool(_kPremium) ?? false;
    final ts = prefs.getInt(_kCheckedAt);
    _premiumCheckedAt = ts == null ? null : DateTime.fromMillisecondsSinceEpoch(ts);
    // Cache lokal hanya dipercaya maks. 7 hari tanpa pengecekan ulang.
    if (_premiumCheckedAt != null &&
        DateTime.now().difference(_premiumCheckedAt!) > const Duration(days: 7)) {
      _premium = false;
    }
    notifyListeners();

    try {
      storeAvailable = await _iap.isAvailable();
      if (!storeAvailable) {
        loading = false;
        notifyListeners();
        return;
      }
      _sub = _iap.purchaseStream.listen(
        _onPurchases,
        onError: (Object e) {
          error = e.toString();
          purchasing = false;
          notifyListeners();
        },
      );
      final res = await _iap.queryProductDetails(AppConfig.productIds);
      products = res.productDetails
        ..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
      if (res.error != null) error = res.error!.message;
      // Mengecek ulang langganan yang masih aktif di toko.
      await _iap.restorePurchases();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> buy(ProductDetails product) async {
    error = null;
    purchasing = true;
    notifyListeners();
    try {
      await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(
          productDetails: product,
          applicationUserName: uid,
        ),
      );
    } catch (e) {
      error = e.toString();
      purchasing = false;
      notifyListeners();
    }
  }

  Future<void> restore() async {
    error = null;
    purchasing = true;
    notifyListeners();
    await _iap.restorePurchases();
    // Hasil datang lewat purchaseStream; matikan indikator setelah jeda.
    Future.delayed(const Duration(seconds: 3), () {
      purchasing = false;
      notifyListeners();
    });
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (!AppConfig.productIds.contains(p.productID)) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          purchasing = true;
          break;
        case PurchaseStatus.error:
          error = p.error?.message ?? 'Pembelian gagal';
          purchasing = false;
          break;
        case PurchaseStatus.canceled:
          purchasing = false;
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final ok = await _verify(p);
          if (ok) await _setPremium(true);
          purchasing = false;
          break;
      }
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
    notifyListeners();
  }

  /// Verifikasi struk. Tanpa server, pembelian dari toko dianggap valid
  /// (cukup untuk uji coba, TIDAK aman untuk produksi – lihat README).
  Future<bool> _verify(PurchaseDetails p) async {
    if (AppConfig.receiptVerifyUrl.isEmpty) return true;
    try {
      final res = await http.post(
        Uri.parse(AppConfig.receiptVerifyUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'platform': defaultTargetPlatform.name,
          'productId': p.productID,
          'verificationData': p.verificationData.serverVerificationData,
          'uid': uid,
        }),
      );
      return res.statusCode == 200 &&
          (jsonDecode(res.body) as Map)['active'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _setPremium(bool v) async {
    _premium = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPremium, v);
    await prefs.setInt(_kCheckedAt, DateTime.now().millisecondsSinceEpoch);
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
