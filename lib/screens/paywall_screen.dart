import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/subscription_service.dart';

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sub = context.watch<SubscriptionService>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Premium')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.workspace_premium, size: 72, color: Colors.amber),
          const SizedBox(height: 8),
          Text('${AppConfig.appName} Premium',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          for (final b in const [
            'Nonton anime & donghua tanpa iklan',
            'Tanpa iklan sebelum & di antara episode',
            'Tanpa banner iklan di seluruh aplikasi',
            'Dukung pengembangan aplikasi',
          ])
            ListTile(
              dense: true,
              leading: const Icon(Icons.check_circle, color: Colors.greenAccent),
              title: Text(b),
            ),
          const SizedBox(height: 16),
          if (sub.isPremium)
            Card(
              color: Colors.green.withValues(alpha: 0.15),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Text('✅ Kamu sudah Premium. Selamat menonton tanpa iklan!',
                    textAlign: TextAlign.center),
              ),
            )
          else if (sub.loading)
            const Center(child: CircularProgressIndicator())
          else if (!sub.storeAvailable)
            const Text('Toko (Google Play / App Store) tidak tersedia di perangkat ini.',
                textAlign: TextAlign.center)
          else if (sub.products.isEmpty)
            const Text(
                'Paket langganan belum tersedia. Pastikan ID produk sudah dibuat di '
                'Play Console / App Store Connect (lihat README).',
                textAlign: TextAlign.center)
          else
            ...sub.products.map((p) => _PlanTile(product: p, busy: sub.purchasing)),
          if (sub.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(sub.error!,
                  textAlign: TextAlign.center, style: TextStyle(color: cs.error)),
            ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: sub.purchasing ? null : sub.restore,
            child: const Text('Pulihkan pembelian'),
          ),
          Text(
            'Langganan diperpanjang otomatis kecuali dibatalkan minimal 24 jam '
            'sebelum periode berakhir. Kelola atau batalkan di pengaturan akun '
            'Google Play / App Store.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.product, required this.busy});
  final ProductDetails product;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final yearly = product.id == AppConfig.premiumYearlyId;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: yearly ? Colors.amber : Colors.transparent, width: 2),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(yearly ? 'Tahunan' : 'Bulanan',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(yearly ? 'Paling hemat' : 'Fleksibel, batalkan kapan saja'),
        trailing: FilledButton(
          onPressed: busy ? null : () => context.read<SubscriptionService>().buy(product),
          child: Text(product.price),
        ),
      ),
    );
  }
}
