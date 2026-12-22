import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../../../core/widgets/scrolls_behind_header.dart';

/// Page shell for a titled screen. The home screen does not use this.
class WeatherScaffold extends StatelessWidget {
  const WeatherScaffold({
    super.key,
    required this.title,
    required this.body,
    this.spoken,
    this.backgroundColor,
    this.showReadScreen = true,
  });

  final String title;
  final Widget body;
  final String? spoken;

  /// Page fill. Empty uses the same cream (or black) as the rest of the app.
  final Color? backgroundColor;
  final bool showReadScreen;

  @override
  Widget build(BuildContext context) {
    final Color page = backgroundColor ?? pageBackground(context);
    return Scaffold(
      backgroundColor: page,
      body: SafeArea(
        top: false,
        child: ScrollsBehindHeader(
          header: ScreenAppBar(
            title: title,
            spoken: spoken,
            backgroundColor: page,
            foregroundColor: AppTone.ink,
            readScreenColor: AppColors.greenText,
            showReadScreen: showReadScreen,
          ),
          body: body,
        ),
      ),
    );
  }
}
