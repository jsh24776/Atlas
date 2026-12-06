import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coach_avatar_image.dart';
import '../widgets/inset_grouped_list.dart';
import '../utils/validators.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/peso_formatter.dart';
import 'change_password_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AtlasState state;

  const ProfileScreen({super.key, required this.state});

  String _getInitials(String name) {
    if (name.trim().isEmpty) return 'AT';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Widget _buildStatCard(String label, String value, bool isDark,
      {bool isGreen = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        decoration: ShapeDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          shape: ContinuousRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(24.0)),
            side: BorderSide(
              color: isDark ? AppColors.darkHairline : AppColors.lightHairline,
              width: 0.5,
            ),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.tabularDataMedium.copyWith(
                fontSize: 16.0,
                color: isGreen
                    ? AppColors.successGreen
                    : (isDark ? Colors.white : Colors.black),
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                fontSize: 10.0,
                color: isDark
                    ? AppColors.darkSecondaryText
                    : AppColors.lightSecondaryText,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showAppearanceError(
    ScaffoldMessengerState messenger,
    Object error,
    StackTrace stack,
  ) {
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          FirebaseErrorMapper.map(error, stackTrace: stack),
        ),
      ),
    );
  }

  Future<void> _toggleTheme(BuildContext context, ThemeMode mode) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.toggleTheme(mode);
    } on StateError catch (error, stack) {
      _showAppearanceError(messenger, error, stack);
    } on PlatformException catch (error, stack) {
      _showAppearanceError(messenger, error, stack);
    } on MissingPluginException catch (error, stack) {
      _showAppearanceError(messenger, error, stack);
    }
  }

  Future<void> _toggleUnits(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.toggleUnits();
    } on StateError catch (error, stack) {
      _showAppearanceError(messenger, error, stack);
    } on PlatformException catch (error, stack) {
      _showAppearanceError(messenger, error, stack);
    } on MissingPluginException catch (error, stack) {
      _showAppearanceError(messenger, error, stack);
    }
  }

  void _showEditProfileSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nameController = TextEditingController(text: state.coachName);
    final specialtyController =
        TextEditingController(text: state.coachSpecialty);
    final phoneController =
        TextEditingController(text: state.activeCoach.phone);
    final formKey = GlobalKey<FormState>();
    String? currentAvatar = state.coachAvatarUrl;
    String? currentPhotoBase64 = state.activeCoach.photoBase64;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.screenMargin,
                right: AppSpacing.screenMargin,
                top: 16.0,
                bottom: bottomInset + 24.0,
              ),
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Pull indicator bar
                      Center(
                        child: Container(
                          width: 36.0,
                          height: 5.0,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white24 : Colors.black12,
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16.0),

                      // Sheet Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Cancel',
                              style: AppTypography.body.copyWith(
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          ),
                          Text(
                            'Edit Profile',
                            style: AppTypography.headline
                                .copyWith(fontWeight: FontWeight.w700),
                          ),
                          TextButton(
                            onPressed: () async {
                              if (formKey.currentState?.validate() != true) {
                                return;
                              }
                              HapticFeedback.lightImpact();
                              try {
                                await state.updateCoachProfile(
                                  name: nameController.text.trim(),
                                  specialty: specialtyController.text.trim(),
                                  phone: phoneController.text.trim(),
                                  avatarUrl: currentAvatar,
                                  photoBase64: currentPhotoBase64,
                                );
                              } catch (error, stack) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(FirebaseErrorMapper.map(error,
                                        stackTrace: stack)),
                                  ),
                                );
                                return;
                              }
                              if (!context.mounted) return;
                              Navigator.pop(context);
                            },
                            child: Text(
                              'Done',
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20.0),

                      // Avatar Preview & Upload / Change
                      Center(
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                Container(
                                  width: 90.0,
                                  height: 90.0,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDark
                                        ? const Color(0xFF2C2C2E)
                                        : const Color(0xFFE5E5EA),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white12
                                          : Colors.black12,
                                      width: 2.0,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: coachAvatarImageProvider(currentAvatar,
                                              photoBase64:
                                                  currentPhotoBase64) !=
                                          null
                                      ? Image(
                                          image: coachAvatarImageProvider(
                                              currentAvatar,
                                              photoBase64: currentPhotoBase64)!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Center(
                                            child: Text(
                                              _getInitials(nameController.text),
                                              style: const TextStyle(
                                                  fontSize: 28.0,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        )
                                      : Center(
                                          child: Text(
                                            _getInitials(nameController.text),
                                            style: const TextStyle(
                                                fontSize: 28.0,
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(6.0),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white : Colors.black,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.camera_alt,
                                    size: 14.0,
                                    color: isDark ? Colors.black : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10.0),
                            Wrap(
                              spacing: 8.0,
                              children: [
                                TextButton.icon(
                                  onPressed: () async {
                                    try {
                                      final photo =
                                          await ImagePicker().pickImage(
                                        source: ImageSource.gallery,
                                        imageQuality: 70,
                                        maxWidth: 300,
                                        maxHeight: 300,
                                      );
                                      if (!context.mounted || photo == null) {
                                        return;
                                      }
                                      final bytes = await photo.readAsBytes();
                                      if (!context.mounted) return;
                                      if (bytes.length > 70 * 1024) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Photo is too large. Choose a smaller image.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      setSheetState(() {
                                        currentAvatar = null;
                                        currentPhotoBase64 =
                                            base64Encode(bytes);
                                      });
                                    } on PlatformException catch (error) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Could not select photo: ${error.message ?? error.code}',
                                          ),
                                        ),
                                      );
                                    } catch (error, stack) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(FirebaseErrorMapper.map(
                                            error,
                                            stackTrace: stack,
                                          )),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.photo_library_outlined,
                                      size: 16.0),
                                  label: const Text('Choose from device',
                                      style: TextStyle(fontSize: 13.0)),
                                ),
                                if (currentAvatar != null)
                                  TextButton.icon(
                                    onPressed: () {
                                      setSheetState(() {
                                        currentAvatar = null;
                                        currentPhotoBase64 = null;
                                      });
                                    },
                                    icon: const Icon(Icons.delete_outline,
                                        size: 16.0),
                                    label: const Text('Remove Photo',
                                        style: TextStyle(fontSize: 13.0)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20.0),

                      // Coach Name Field
                      Text(
                        'COACH NAME',
                        style: AppTypography.caption.copyWith(
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14.0),
                        child: TextFormField(
                          controller: nameController,
                          validator: AtlasValidators.fullName,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontSize: 15.0),
                          decoration: const InputDecoration(
                            hintText: 'Your Full Name',
                            border: InputBorder.none,
                          ),
                          onChanged: (_) => setSheetState(() {}),
                        ),
                      ),
                      const SizedBox(height: 16.0),

                      Text(
                        'PHONE NUMBER',
                        style: AppTypography.caption.copyWith(
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14.0),
                        child: TextFormField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: AtlasValidators.phoneInputFormatters,
                          validator: AtlasValidators.phone,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontSize: 15.0),
                          decoration: const InputDecoration(
                            hintText: '11-digit phone number',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16.0),

                      // Specialty / Title Field
                      Text(
                        'SPECIALTY & BIO',
                        style: AppTypography.caption.copyWith(
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14.0),
                        child: TextField(
                          controller: specialtyController,
                          style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontSize: 15.0),
                          decoration: const InputDecoration(
                            hintText: 'Head Strength & Conditioning Coach',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24.0),

                      // Save Button
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? Colors.white : Colors.black,
                          foregroundColor: isDark ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14.0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          if (formKey.currentState?.validate() != true) return;
                          HapticFeedback.lightImpact();
                          try {
                            await state.updateCoachProfile(
                              name: nameController.text.trim(),
                              specialty: specialtyController.text.trim(),
                              phone: phoneController.text.trim(),
                              avatarUrl: currentAvatar,
                              photoBase64: currentPhotoBase64,
                            );
                          } catch (error, stack) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(FirebaseErrorMapper.map(error,
                                    stackTrace: stack)),
                              ),
                            );
                            return;
                          }
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        },
                        child: const Text('Save Profile Changes',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin,
                  vertical: 12.0,
                ),
                child: Column(
                  children: [
                    // Top Edit Profile Action Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Coach Dossier',
                            style:
                                AppTypography.title.copyWith(fontSize: 22.0)),
                        TextButton.icon(
                          onPressed: () => _showEditProfileSheet(context),
                          icon: const Icon(Icons.edit_outlined, size: 16.0),
                          label: const Text('Edit',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          style: TextButton.styleFrom(
                            foregroundColor:
                                isDark ? Colors.white : Colors.black,
                            backgroundColor: isDark
                                ? const Color(0xFF2C2C2E)
                                : const Color(0xFFE5E5EA),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20.0)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12.0, vertical: 6.0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20.0),

                    // Coach Hero Card (Clickable to Edit)
                    GestureDetector(
                      onTap: () => _showEditProfileSheet(context),
                      child: Container(
                        padding: const EdgeInsets.all(18.0),
                        decoration: BoxDecoration(
                          color:
                              isDark ? const Color(0xFF1C1C1E) : Colors.white,
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF2C2C2E)
                                : const Color(0xFFE5E5EA),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Avatar
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                Container(
                                  width: 64.0,
                                  height: 64.0,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDark
                                        ? const Color(0xFF2C2C2E)
                                        : const Color(0xFFE5E5EA),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: coachAvatarImageProvider(
                                              state.coachAvatarUrl,
                                              photoBase64: state
                                                  .activeCoach.photoBase64) !=
                                          null
                                      ? Image(
                                          image: coachAvatarImageProvider(
                                              state.coachAvatarUrl,
                                              photoBase64: state
                                                  .activeCoach.photoBase64)!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Center(
                                            child: Text(
                                              _getInitials(state.coachName),
                                              style: const TextStyle(
                                                  fontSize: 22.0,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        )
                                      : Center(
                                          child: Text(
                                            _getInitials(state.coachName),
                                            style: const TextStyle(
                                                fontSize: 22.0,
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(4.0),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white : Colors.black,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.camera_alt,
                                    size: 11.0,
                                    color: isDark ? Colors.black : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16.0),
                            // Name & Specialty
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          state.coachName,
                                          style: AppTypography.headline
                                              .copyWith(fontSize: 18.0),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4.0),
                                      Icon(
                                        Icons.verified,
                                        size: 16.0,
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    state.coachSpecialty,
                                    style: AppTypography.subhead.copyWith(
                                      color: isDark
                                          ? AppColors.darkSecondaryText
                                          : AppColors.lightSecondaryText,
                                      fontSize: 13.0,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6.0),
                                  Text(
                                    'Tap to edit profile & photo',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white38
                                          : Colors.black38,
                                      fontSize: 11.0,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: isDark ? Colors.white24 : Colors.black26,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4 Coaching Metrics Grid
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin, vertical: 4.0),
                child: Row(
                  children: [
                    _buildStatCard(
                        'Athletes', '${state.activeClientsCount}', isDark),
                    const SizedBox(width: 8.0),
                    _buildStatCard(
                        'This Week', '${state.weeklySessionsCount}', isDark),
                    const SizedBox(width: 8.0),
                    _buildStatCard(
                        'Adherence', '${state.adherenceRate}%', isDark,
                        isGreen: true),
                    const SizedBox(width: 8.0),
                    _buildStatCard(
                        'Coached', '${state.totalHoursCoached}h', isDark),
                  ],
                ),
              ),
            ),

            // Coach Compensation & Earnings Group
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: 'My Earnings & Commission',
                children: [
                  ListTile(
                    title: const Text('Total Recorded Earnings'),
                    trailing: Text(
                      PesoFormatter.format(state.currentCoachTotalEarned),
                      style: AppTypography.headline.copyWith(
                        color: AppColors.successGreen,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  ListTile(
                    title: const Text('Pending Payout Authorization'),
                    trailing: Text(
                      PesoFormatter.format(state.currentCoachPendingPayout),
                      style: AppTypography.headline.copyWith(
                        color: state.currentCoachPendingPayout > 0
                            ? Colors.orange
                            : (isDark ? Colors.white70 : Colors.black54),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  ListTile(
                    title: const Text('Commission Model'),
                    trailing: Text(
                      state.activeCoach.commissionType ==
                              CommissionType.percentage
                          ? '${(state.activeCoach.commissionRate * 100).toStringAsFixed(0)}% per session'
                          : '${PesoFormatter.format(state.activeCoach.commissionRate)} fixed / session',
                      style: AppTypography.footnote.copyWith(
                        color: isDark
                            ? AppColors.darkSecondaryText
                            : AppColors.lightSecondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Inset Preferences Group
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: 'Preferences & System',
                children: [
                  SwitchListTile(
                    title: const Text('Dark Mode'),
                    value: isDark,
                    onChanged: (val) => _toggleTheme(
                      context,
                      val ? ThemeMode.dark : ThemeMode.light,
                    ),
                  ),
                  ListTile(
                    title: const Text('Weight Units'),
                    trailing: Text(state.isKg ? 'kg' : 'lb',
                        style: AppTypography.headline),
                    onTap: () => _toggleUnits(context),
                  ),
                  ListTile(
                    title: const Text('Certifications'),
                    subtitle: Text(
                      state.certifications.join(', '),
                      style: AppTypography.footnote.copyWith(
                        color: isDark
                            ? AppColors.darkSecondaryText
                            : AppColors.lightSecondaryText,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ListTile(
                    title: const Text('Session Buffer Window'),
                    trailing: Text('${state.bufferMinutes} min',
                        style: AppTypography.footnote),
                  ),
                  ListTile(
                    title: const Text('Max Daily Capacity'),
                    trailing: Text('${state.maxDailySessions} athletes',
                        style: AppTypography.footnote),
                  ),
                ],
              ),
            ),

            // Account Session
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: 'Account',
                children: [
                  if (state.hasCurrentAccount)
                    ListTile(
                      leading: const Icon(Icons.lock_outline_rounded),
                      title: const Text('Change Password'),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChangePasswordScreen(state: state),
                          ),
                        );
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded),
                    title: Text(
                      state.isLoggingOut ? 'Signing Out…' : 'Sign Out',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: state.isLoggingOut
                        ? null
                        : () async {
                            HapticFeedback.mediumImpact();
                            try {
                              await state.logout();
                            } catch (error, stack) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(FirebaseErrorMapper.map(
                                    error,
                                    stackTrace: stack,
                                  )),
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.of(context).padding.bottom + 88.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
