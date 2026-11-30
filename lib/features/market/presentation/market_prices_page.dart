import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/screen_app_bar.dart';
import 'market_board_view.dart';

/// Full price board. Opened from the home "view all" prices action.
class MarketPricesPage extends StatelessWidget {
  const MarketPricesPage({super.key, this.crops = true});

  /// Kept so older call sites still compile. The board starts on crops.
  final bool crops;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          ScreenAppBar(title: crops ? l10n.crops : l10n.livestock),
          Expanded(
            child: ListView(
              clipBehavior: Clip.none,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[MarketBoardView(crops: crops)],
            ),
          ),
        ],
      ),
    );
  }
}
