import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/subscription_service.dart';
import 'paywall_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final premium = context.watch<SubscriptionService>().isPremium;
    final user = auth.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        children: [
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 44,
            backgroundImage: user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
            child: user?.photoURL == null ? const Icon(Icons.person, size: 44) : null,
          ),
          const SizedBox(height: 12),
          Text(user?.displayName ?? (auth.isGuest ? 'Tamu (mode demo)' : 'Pengguna'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          Text(user?.email ?? '', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Center(
            child: Chip(
              avatar: Icon(premium ? Icons.workspace_premium : Icons.person_outline,
                  color: premium ? Colors.amber : null, size: 18),
              label: Text(premium ? 'Premium • Bebas Iklan' : 'Akun Gratis'),
            ),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.workspace_premium, color: Colors.amber),
            title: Text(premium ? 'Status langganan' : 'Upgrade ke Premium'),
            subtitle: Text(premium ? 'Aktif' : 'Nonton tanpa iklan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const PaywallScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Keluar'),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Keluar dari akun?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                    FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Keluar')),
                  ],
                ),
              );
              if (ok == true) await auth.signOut();
            },
          ),
        ],
      ),
    );
  }
}
