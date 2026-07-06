import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../cubits/profile_cubit.dart';
import 'photo_sheet.dart';
import 'edit_allergy_screen.dart';
import 'edit_profile_screen.dart';
import '../widgets/shared.dart';
import '../widgets/profile_menu_card.dart';
import 'dart:io';
import '../services/profile_service.dart';
import 'settings_screen.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/device_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  ProfileLoaded? _lastLoaded;
  String? _localAvatarPath;

  @override
  void initState() {
    super.initState();
    // Force a refetch on every visit rather than trusting the cubit's
    // in-session cache — the server-side profile (avatar, weight, etc.)
    // can change outside the app (another device, an admin/API call), and
    // Home already always shows current data via its own uncached read.
    context.read<ProfileCubit2>().loadProfile(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit2, ProfileState>(
      listener: (context, state) {
        if (state is ProfileLoaded) {
          _lastLoaded = state;
        }
        if (state is ProfileError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
        if (state is AvatarUploadSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Photo updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
        if (state is AvatarRemoveSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Photo removed successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      },
      builder: (context, state) {
        if (_lastLoaded != null) {
          return _buildProfileContent(context, _lastLoaded!);
        }

        if (state is ProfileLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Failed to load profile'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<ProfileCubit2>().loadProfile(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileContent(BuildContext context, ProfileLoaded state) {
    final profile = state.userProfile.profile;
    final goals = state.goals;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.arrow_back,
                      size: 24,
                      color: Color(0xFF0F3A20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ProfileAvatar(
                imageUrl: _localAvatarPath ?? state.avatarUrl,
                onEditTap: () => _handleAvatarEdit(context),
                onViewTap: () => _handleAvatarView(
                  context,
                  _localAvatarPath ?? state.avatarUrl,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                profile.name ?? 'User',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F8F1),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE0EFE0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      size: 16,
                      color: Color(0xFF7CB342),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.read<ProfileCubit2>().getGoalDisplay(
                        goals?.goalType,
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF7CB342),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'One step at a time, one better you.',
                style: TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
              ),
              const SizedBox(height: 24),
              ProfileMenuCard(
                icon: Icons.person_outline,
                title: 'Edit Profile',
                subtitle: 'Update your personal information',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EditProfilePage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              ProfileMenuCard(
                icon: Icons.ac_unit,
                title: 'Allergies & Intolerances',
                subtitle: 'Manage your allergies and food restrictions',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EditAllergiesPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              ProfileMenuCard(
                icon: Icons.notifications_none_outlined,
                title: 'Notifications Preferences',
                subtitle: 'Manage your meal, water and streak reminders',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _handleLogout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF0F0),
                    foregroundColor: const Color(0xFFD32F2F),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(
                    Icons.logout,
                    color: Color(0xFFD32F2F),
                    size: 20,
                  ),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(
                      color: Color(0xFFD32F2F),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: const Color(0xFFE0E0E0), borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            Container(
              width: 60, height: 60,
              decoration: const BoxDecoration(
                color: Color(0xFFFFEBEE),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded, color: Color(0xFFE53935), size: 30),
            ),
            const SizedBox(height: 16),
            const Text(
              'Log Out',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 8),
            const Text(
              'Are you sure you want to log out?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF888888), fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFDDDDDD)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Cancel',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF888888))),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Log Out',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );

    if (shouldLogout != true) return;
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // FCM cleanup is best-effort and network/Play-Services dependent — if
      // it throws, it must not stop the actual logout (clearing the local
      // session) from happening below.
      try {
        final fcmToken = await NotificationService.getToken();
        if (fcmToken != null) await DeviceService.unregisterToken(fcmToken);
      } catch (_) {}

      final logService = LogoutService();
      await logService.logout();
      // Local reminders are scheduled per-user; without this they keep
      // firing under whoever logs into this device next.
      await NotificationService.cancelAllReminders();
      if (mounted) Navigator.pop(context);
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleAvatarView(BuildContext context, String? imageUrl) {
    if (imageUrl == null) return;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (ctx, anim, _, child) =>
          FadeTransition(opacity: anim, child: child),
      pageBuilder: (ctx, _, _) {
        return SafeArea(
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  child: imageUrl.startsWith('http')
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          cacheKey: ApiConstants.imageCacheKey(imageUrl),
                          fit: BoxFit.contain)
                      : Image.file(File(imageUrl), fit: BoxFit.contain),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleAvatarEdit(BuildContext context) async {
    final currentImageUrl = _lastLoaded?.avatarUrl;
    final cubit = context.read<ProfileCubit2>();

    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) =>
          ChangeProfilePhotoSheet(currentImageUrl: currentImageUrl),
    );

    if (result == 'remove') {
      setState(() => _localAvatarPath = null);
      try {
        await cubit.removeAvatar();
      } catch (_) {
        // error shown via ProfileError listener
      }
    } else if (result != null && result.startsWith('/')) {
      setState(() => _localAvatarPath = result);
      try {
        await cubit.uploadAvatar(File(result));
        // On success, _localAvatarPath is cleared by the AvatarUploadSuccess listener
        // after _lastLoaded has been updated with the new avatar URL.
      } catch (_) {
        // error shown via ProfileError listener
        if (mounted) setState(() => _localAvatarPath = null);
      }
    }
  }
}
