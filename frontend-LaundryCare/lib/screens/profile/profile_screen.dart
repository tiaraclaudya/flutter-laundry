import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clay.dart';
import '../../core/theme.dart';
import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../providers.dart';

/// Tab profil (dipakai pelanggan dan admin).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    final initial = user.name.trim().isEmpty ? '?' : user.name.trim()[0].toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Text('Profil', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        ClayCard(
          radius: 34,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              ClayCard(
                radius: 50,
                color: user.isAdmin ? ClayColors.lilac : ClayColors.primary,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  width: 86,
                  height: 86,
                  child: Center(
                    child: Text(initial,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 38,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(user.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              ClayPill(
                label: user.isAdmin ? 'Admin' : 'Pelanggan',
                color: user.isAdmin ? ClayColors.lilac : ClayColors.primary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ClayCard(
          child: Column(
            children: [
              _row(Icons.alternate_email_rounded, 'Username', user.username),
              _row(Icons.mail_rounded, 'Email', user.email),
              _row(Icons.phone_rounded, 'No. HP', user.phone ?? '-'),
              if (!user.isAdmin)
                _row(Icons.meeting_room_rounded, 'Kamar', user.roomNumber ?? '-'),
            ],
          ),
        ),
        const SizedBox(height: 22),
        ClayButton(
          label: 'Edit Profil',
          icon: Icons.edit_rounded,
          onPressed: () => _editProfile(context, ref, user),
        ),
        const SizedBox(height: 14),
        ClayButton(
          label: 'Ganti Password',
          icon: Icons.lock_reset_rounded,
          color: ClayColors.lilac,
          onPressed: () => _changePassword(context, ref),
        ),
        const SizedBox(height: 14),
        ClayButton(
          label: 'Keluar',
          icon: Icons.logout_rounded,
          color: const Color(0xFFE5675A),
          onPressed: () => _logout(context, ref),
        ),
      ],
    );
  }

  Widget _row(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: ClayColors.primary, size: 22),
            const SizedBox(width: 12),
            SizedBox(
              width: 80,
              child: Text(label,
                  style: const TextStyle(color: ClayColors.textSoft)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ClayColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text('Keluar?'),
        content: const Text('Anda harus login lagi untuk memakai aplikasi.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (ok == true) await ref.read(authProvider.notifier).logout();
  }

  Future<void> _editProfile(
      BuildContext context, WidgetRef ref, AppUser user) async {
    final name = TextEditingController(text: user.name);
    final phone = TextEditingController(text: user.phone);
    final room = TextEditingController(text: user.roomNumber);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ClayColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
      builder: (ctx) => _Sheet(
        title: 'Edit profil',
        child: Column(
          children: [
            ClayTextField(label: 'Nama lengkap', controller: name),
            const SizedBox(height: 14),
            ClayTextField(
                label: 'No. HP',
                controller: phone,
                keyboardType: TextInputType.phone),
            if (!user.isAdmin) ...[
              const SizedBox(height: 14),
              ClayTextField(label: 'Nomor kamar', controller: room),
            ],
            const SizedBox(height: 22),
            _SaveButton(onSave: () async {
              if (name.text.trim().length < 2) {
                throw Exception('Nama minimal 2 karakter');
              }
              await ref.read(authProvider.notifier).updateProfile(
                    name: name.text,
                    phone: phone.text,
                    roomNumber: room.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx, true);
            }),
          ],
        ),
      ),
    );

    name.dispose();
    phone.dispose();
    room.dispose();
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profil diperbarui')));
    }
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ClayColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
      builder: (ctx) => _Sheet(
        title: 'Ganti password',
        child: Column(
          children: [
            ClayTextField(
                label: 'Password saat ini', controller: current, obscure: true),
            const SizedBox(height: 14),
            ClayTextField(
                label: 'Password baru', controller: next, obscure: true),
            const SizedBox(height: 14),
            ClayTextField(
                label: 'Ulangi password baru',
                controller: confirm,
                obscure: true),
            const SizedBox(height: 22),
            _SaveButton(onSave: () async {
              if (next.text.length < 6) {
                throw Exception('Password baru minimal 6 karakter');
              }
              if (next.text != confirm.text) {
                throw Exception('Konfirmasi password tidak sama');
              }
              await ref
                  .read(authRepoProvider)
                  .changePassword(current.text, next.text);
              if (ctx.mounted) Navigator.pop(ctx, true);
            }),
          ],
        ),
      ),
    );

    current.dispose();
    next.dispose();
    confirm.dispose();
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Password berhasil diubah')));
    }
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 18),
              child,
            ],
          ),
        ),
      );
}

/// Tombol simpan dengan state loading; error ditampilkan lewat SnackBar.
class _SaveButton extends StatefulWidget {
  const _SaveButton({required this.onSave});

  final Future<void> Function() onSave;

  @override
  State<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<_SaveButton> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) => ClayButton(
        label: 'Simpan',
        icon: Icons.save_rounded,
        loading: _loading,
        onPressed: () async {
          setState(() => _loading = true);
          try {
            await widget.onSave();
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(errorMessage(e))));
            }
          } finally {
            if (mounted) setState(() => _loading = false);
          }
        },
      );
}
