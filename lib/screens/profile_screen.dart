import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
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
  late Future<Uint8List?> _profilePhoto;
  bool _isUpdatingPhoto = false;

  @override
  void initState() {
    super.initState();
    _profilePhoto = AuthService.getProfilePhoto();
    _loadProfile();
  }

  Future<void> _changeProfilePhoto() async {
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (photo == null || !mounted) return;

      setState(() => _isUpdatingPhoto = true);
      await AuthService.updateProfilePhoto(photo);
      if (!mounted) return;
      setState(() => _profilePhoto = AuthService.getProfilePhoto());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui foto profil: $error')),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingPhoto = false);
    }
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
    Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  Widget _sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(title.toUpperCase(), style: AppTextStyles.overline),
    );
  }

  Widget _buildAccountHeader() {
    final name = _user?['name'] as String?;
    final initial = name == null || name.trim().isEmpty
        ? 'U'
        : name.trim()[0].toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        children: [
          FutureBuilder<Uint8List?>(
            future: _profilePhoto,
            builder: (context, snapshot) {
              final photo = snapshot.data;
              return CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.surface,
                backgroundImage: photo == null ? null : MemoryImage(photo),
                child: photo == null
                    ? Text(
                        initial,
                        style: AppTextStyles.heading.copyWith(
                          color: AppColors.primary,
                        ),
                      )
                    : null,
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _isUpdatingPhoto ? null : _changeProfilePhoto,
            icon: _isUpdatingPhoto
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.photo_camera_outlined),
            label: Text(
              _isUpdatingPhoto ? 'Mengunggah...' : 'Ubah foto profil',
            ),
          ),
          FutureBuilder<Uint8List?>(
            future: _profilePhoto,
            builder: (context, snapshot) {
              if (!snapshot.hasError) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => setState(
                  () => _profilePhoto = AuthService.getProfilePhoto(),
                ),
                child: const Text('Foto gagal dimuat. Coba lagi'),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notificationsEnabled = widget.reminderService.notificationsEnabled;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          _buildAccountHeader(),
          const SizedBox(height: AppSpacing.xl),
          _sectionHeading('Akun'),
          _SettingsCard(
            children: [
              _SettingsTile(
                icon: Icons.person_outline_rounded,
                title: 'Nama',
                subtitle:
                    _user?['name'] as String? ??
                    _profileError ??
                    'Memuat profil...',
                onTap: _user == null ? null : _editName,
                trailing: _user == null
                    ? null
                    : const Icon(Icons.edit_outlined, size: 20),
              ),
              const _SettingsDivider(),
              _SettingsTile(
                icon: Icons.mail_outline_rounded,
                title: 'Email',
                subtitle: _user?['email'] as String? ?? ' ',
              ),
              if (_profileError != null && _user == null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _loadProfile,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba muat profil lagi'),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _sectionHeading('Data akun'),
          const _SettingsCard(
            children: [
              _SettingsTile(
                icon: Icons.cloud_done_outlined,
                title: 'Tersimpan di akun',
                subtitle: 'Tugas dan profil tersimpan di server. Perubahan memerlukan koneksi internet.',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _sectionHeading('Pengaturan aplikasi'),
          _SettingsCard(
            children: [
              _SettingsTile(
                icon: notificationsEnabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                title: 'Pengingat',
                subtitle: kIsWeb
                    ? 'Tidak tersedia di Web'
                    : notificationsEnabled
                    ? 'Notifikasi lokal aktif'
                    : 'Izin notifikasi belum diberikan',
                trailing: notificationsEnabled
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                      )
                    : null,
              ),
              if (!kIsWeb && !notificationsEnabled) ...[
                const _SettingsDivider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _isRequestingPermission
                          ? null
                          : _requestNotificationPermission,
                      child: Text(
                        _isRequestingPermission
                            ? 'Meminta izin...'
                            : 'Aktifkan notifikasi',
                      ),
                    ),
                  ),
                ),
              ],
              if (_permissionMessage case final message?) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Text(message, style: AppTextStyles.caption),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _sectionHeading('Tentang'),
          FutureBuilder<PackageInfo>(
            future: _appInfo,
            builder: (context, snapshot) {
              final version = snapshot.hasData
                  ? 'Versi ${snapshot.data!.version} • Build ${snapshot.data!.buildNumber}'
                  : snapshot.hasError
                  ? 'Versi aplikasi tidak dapat dimuat.'
                  : 'Memuat versi aplikasi...';
              return _SettingsCard(
                children: [
                  _SettingsTile(
                    icon: Icons.info_outline_rounded,
                    title: 'OnTimeIn',
                    subtitle: version,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Keluar dari akun'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.coral,
              side: const BorderSide(color: AppColors.coral),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
        ),
        child: Icon(icon, color: AppColors.primary, size: 21),
      ),
      title: Text(title, style: AppTextStyles.body),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Text(subtitle, style: AppTextStyles.caption),
      ),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.mutedInk,
                )),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 72,
      endIndent: AppSpacing.lg,
      color: AppColors.line,
    );
  }
}
