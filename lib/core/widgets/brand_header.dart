import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/app_preferences.dart';
import '../constants/app_images.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'accessible_tap_target.dart';
import 'read_screen_button.dart';

class BrandHeader extends ConsumerWidget {
  const BrandHeader({
    super.key,
    required this.mark,
    required this.title,
    required this.notificationsLabel,
    required this.profileLabel,
    this.onNotifications,
    this.onProfile,
    this.onBack,
    this.readScreenLabel,
    this.spoken,
  });

  final String mark;
  final String title;
  final String notificationsLabel;
  final String profileLabel;
  final VoidCallback? onNotifications;
  final VoidCallback? onProfile;
  final VoidCallback? onBack;

  /// When set, the bar shows the logo and Read Screen.
  final String? readScreenLabel;
  final String? spoken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool readScreen =
        readScreenLabel != null && ref.watch(appPreferencesProvider).readScreen;
    final Color ink = AppTone.ink;
    return ColoredBox(
      color: pageBackground(context),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(onBack == null ? 16 : 4, 4, 12, 4),
          child: Row(
            children: <Widget>[
              if (onBack != null)
                AccessibleTapTarget(
                  semanticLabel: MaterialLocalizations.of(context)
                      .backButtonTooltip,
                  onTap: onBack,
                  child: Icon(Icons.arrow_back, color: ink),
                ),
              Semantics(
                label: mark,
                image: true,
                child: Image.asset(
                  AppImages.logo,
                  height: 36,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
              if (readScreenLabel == null) ...<Widget>[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: AppText.section.copyWith(color: ink),
                  ),
                ),
                AccessibleTapTarget(
                  semanticLabel: notificationsLabel,
                  onTap: onNotifications,
                  child: Icon(Icons.notifications_none, color: ink),
                ),
                AccessibleTapTarget(
                  semanticLabel: profileLabel,
                  onTap: onProfile,
                  child: Icon(Icons.person_outline, color: ink),
                ),
              ] else ...<Widget>[
                const Spacer(),
                if (readScreen)
                  ReadScreenButton(
                    label: readScreenLabel!,
                    spoken: (spoken == null || spoken!.trim().isEmpty)
                        ? title
                        : spoken!.trim(),
                    color: ink,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
