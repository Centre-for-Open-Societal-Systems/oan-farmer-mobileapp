import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../../features/profile/application/farmer_profile.dart';
import '../../features/pest_id/data/pest_camera_access.dart';
import '../../features/pest_id/presentation/camera_prompt.dart';
import '../../features/pest_id/presentation/capture_screen.dart';
import '../../app/providers.dart';
import '../../features/settings/application/app_preferences.dart';
import '../../features/auth/application/farmer_session.dart';
import '../../features/auth/data/local_account.dart';
import '../constants/app_images.dart';
import '../theme/app_colors.dart';
import '../widgets/prompt_screen.dart';
import '../widgets/status_screen.dart';

/// Opens the shared [PromptScreen] for each confirmation in the app.
abstract final class AppPrompts {
  static void logout(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    _open(
      context,
      PromptScreen(
        icon: Icons.logout,
        iconColor: const Color(0xFFE09A3E),
        iconBackground: const Color(0xFFF6E6C8),
        title: l10n.logOutQuestion,
        message: l10n.logOutMessage,
        primaryLabel: l10n.logOut,
        secondaryLabel: l10n.cancel,
        onPrimary: () {
          ref.read(accountStoreProvider).clearSecrets();
          ref.read(farmerSessionProvider.notifier).signOut();
          Navigator.of(context).popUntil((Route<void> route) => route.isFirst);
        },
        onSecondary: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  static void deleteAccount(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    _open(
      context,
      PromptScreen(
        icon: Icons.delete_outline,
        iconColor: const Color(0xFFE09A3E),
        iconBackground: const Color(0xFFF6E6C8),
        tone: StatusTone.warning,
        title: l10n.deleteAccountQuestion,
        message: l10n.deleteAccountMessage,
        primaryLabel: l10n.deleteAccount,
        secondaryLabel: l10n.cancel,
        onPrimary: () {
          ref.read(farmerProfileProvider.notifier).clear();
          ref.read(accountStoreProvider).clear();
          ref.read(farmerSessionProvider.notifier).signOut();
          Navigator.of(context).popUntil((Route<void> route) => route.isFirst);
        },
        onSecondary: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  static Future<void> camera(BuildContext context, WidgetRef ref) async {
    final bool granted = await PestCameraAccess.isGranted(
      ref.read(appDatabaseProvider),
    );
    if (!context.mounted) {
      return;
    }
    _open(
      context,
      granted ? const PestIdentifyPage() : const PestCameraPrompt(),
    );
  }

  static void location(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    _open(
      context,
      PromptScreen(
        icon: Icons.location_on_outlined,
        iconColor: AppColors.greenText,
        iconBackground: AppColors.serviceOption,
        title: l10n.allowLocationTitle,
        message: l10n.allowLocationMessage,
        primaryLabel: l10n.allow,
        secondaryLabel: l10n.notNow,
        onPrimary: () => Navigator.of(context).maybePop(),
        onSecondary: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  static void notifications(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    _open(
      context,
      PromptScreen(
        icon: Icons.notifications_none,
        image: AppImages.bell,
        iconBackground: AppColors.serviceOption,
        title: l10n.enableNotificationsTitle,
        message: l10n.enableNotificationsMessage,
        primaryLabel: l10n.enable,
        secondaryLabel: l10n.notNow,
        onPrimary: () {
          ref.read(appPreferencesProvider.notifier).setNotifications(true);
          Navigator.of(context).maybePop();
        },
        onSecondary: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  static void submitApplication(
    BuildContext context, {
    String? message,
    VoidCallback? onSubmitted,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    _open(
      context,
      PromptScreen(
        icon: Icons.description_outlined,
        image: AppImages.memo,
        iconBackground: AppColors.serviceOption,
        title: l10n.submitApplicationTitle,
        message: message ?? l10n.submitApplicationMessage,
        primaryLabel: l10n.submit,
        secondaryLabel: l10n.reviewAgain,
        onPrimary: () {
          Navigator.of(context).maybePop();
          onSubmitted?.call();
        },
        onSecondary: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  static void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}
