import 'package:flutter/material.dart';

import 'screen_app_bar.dart';

/// Same title bar as every other screen: page fill, dark title, green Read Screen.
class LightAppBar extends StatelessWidget {
  const LightAppBar({
    super.key,
    required this.title,
    this.spoken,
    this.onBack,
    this.showReadScreen = true,
  });

  final String title;
  final String? spoken;
  final VoidCallback? onBack;
  final bool showReadScreen;

  @override
  Widget build(BuildContext context) {
    return ScreenAppBar(
      title: title,
      spoken: spoken,
      onBack: onBack,
      showReadScreen: showReadScreen,
    );
  }
}
