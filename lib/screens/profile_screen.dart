import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.reminderService});

  final TaskReminderService reminderService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isRequestingPermission = false;
  String? _permissionMessage;
  late final Future<PackageInfo> _appInfo = PackageInfo.fromPlatform();

  Future<void> _requestNotificationPermission() async {
    setState(() {
      _isRequestingPermission = true;
      _permissionMessage = null;
    });

    try {
      final enabled = await widget.reminderService
          .requestNotificationPermission();
      if (!mounted) return;
      setState(() {
        _permissionMessage = enabled
            ? 'Izin notifikasi aktif.'
            : 'Izin belum diberikan. Periksa pengaturan aplikasi di perangkat.';
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _permissionMessage = 'Gagal meminta izin: $error');
    } finally {
      if (mounted) setState(() => _isRequestingPermission = false);
    }
  }

  Map<String, dynamic>? _user;
  String? _profileError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _profileError = null);
    try {
      final result = await AuthService.getMe();
      if (!mounted) return;
      setState(() => _user = result['data'] as Map<String, dynamic>);
    } catch (error) {
      if (!mounted) return;
      setState(() => _profileError = 'Gagal memuat profil: $error');
    }
  }

  Future<void> _editName() async {
    var name = '${_user?['name'] ?? ''}';

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah nama'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Nama'),
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (newName == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await AuthService.updateName(newName);
      await _loadProfile();
      messenger.showSnackBar(
        const SnackBar(content: Text('Nama berhasil diperbarui.')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengubah nama: $error')),
      );
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final notificationsEnabled = widget.reminderService.notificationsEnabled;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text('Informasi akun', style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.md),
          _ProfileCard(
            icon: Icons.person_outline_rounded,
            title: _user?['name'] as String? ?? 'Akun saya',
            description:
                _user?['email'] as String? ??
                _profileError ??
                'Memuat profil...',
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_user != null)
            OutlinedButton.icon(
              onPressed: _editName,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Ubah nama'),
            )
          else if (_profileError != null)
            OutlinedButton(
              onPressed: _loadProfile,
              child: const Text('Coba lagi'),
            ),
          const SizedBox(height: AppSpacing.md),
          _ProfileCard(
            icon: Icons.storage_outlined,
            title: 'Data lokal di perangkat',
            description:
                'Tugas masih disimpan di perangkat ini dan belum dipisahkan '
                'berdasarkan akun.',
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Pengaturan aplikasi', style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      notificationsEnabled
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_off_outlined,
                      color: notificationsEnabled
                          ? AppColors.success
                          : AppColors.mutedInk,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Notifikasi', style: AppTextStyles.body),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            kIsWeb
                                ? 'Tidak tersedia di Web'
                                : notificationsEnabled
                                ? 'Izin aktif'
                                : 'Izin belum diberikan',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!kIsWeb && !notificationsEnabled) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _isRequestingPermission
                          ? null
                          : _requestNotificationPermission,
                      child: Text(
                        _isRequestingPermission
                            ? 'Meminta izin...'
                            : 'Minta izin notifikasi',
                      ),
                    ),
                  ),
                ],
                if (_permissionMessage case final message?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(message, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FutureBuilder<PackageInfo>(
            future: _appInfo,
            builder: (context, snapshot) {
              final description = snapshot.hasData
                  ? 'Versi ${snapshot.data!.version} '
                        '(build ${snapshot.data!.buildNumber})'
                  : snapshot.hasError
                  ? 'Versi aplikasi tidak dapat dimuat.'
                  : 'Memuat versi aplikasi...';
              return _ProfileCard(
                icon: Icons.info_outline_rounded,
                title: 'Versi aplikasi',
                description: description,
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.body),
                const SizedBox(height: AppSpacing.xs),
                Text(description, style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}