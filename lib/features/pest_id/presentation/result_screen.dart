import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/offline_sync.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../app/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../data/pest_classifier_service.dart';
import 'widgets/pest_widgets.dart';

class PestResultPage extends ConsumerStatefulWidget {
  const PestResultPage({super.key, required this.result, required this.photo});

  final PestIdResult result;
  final Uint8List photo;

  @override
  ConsumerState<PestResultPage> createState() => _PestResultPageState();
}

class _PestResultPageState extends ConsumerState<PestResultPage> {
  bool _saving = false;
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PestIdResult result = widget.result;
    final String name = result.commonName.isEmpty
        ? l10n.podBorerName
        : result.commonName;
    final String scientific = result.scientificName.isEmpty
        ? l10n.podBorerScientific
        : result.scientificName;
    final String summary = result.summary.isEmpty
        ? l10n.podBorerSummary
        : result.summary;
    final List<PestAdvice> actions = result.actions.isEmpty
        ? <PestAdvice>[
            PestAdvice(
              title: l10n.actionMonitorTitle,
              detail: l10n.actionMonitorDetail,
            ),
            PestAdvice(title: l10n.actionHandPick),
            PestAdvice(
              title: l10n.actionNaturalTitle,
              detail: l10n.actionNaturalDetail,
            ),
            PestAdvice(title: l10n.actionConsult),
          ]
        : result.actions;
    final String severityLabel = switch (result.severity) {
      'low' => l10n.severityLow,
      'medium' => l10n.severityMedium,
      _ => l10n.pestSeverityBadge,
    };
    final String banner = switch (result.severity) {
      'low' => l10n.pestSeverityLowBanner,
      'medium' => l10n.pestSeverityMediumBanner,
      _ => l10n.highSeverityBanner,
    };
    final bool lowSeverity = result.severity == 'low';
    final Color severityFill = switch (result.severity) {
      'low' => AppColors.primary,
      'medium' => AppColors.warningAction,
      _ => const Color(0xFFC56A58),
    };
    final String match = l10n.matchPercent(result.confidencePercent);
    final String spoken = <String>[
      l10n.pestResults,
      name,
      match,
      scientific,
      severityLabel,
      summary,
      l10n.recommendedAction,
      for (final PestAdvice action in actions)
        action.detail == null
            ? action.title
            : '${action.title}. ${action.detail}',
      banner,
    ].join('. ');

    return Scaffold(
      backgroundColor: pageBackground(context),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            pestLightBar(title: l10n.pestResults, spoken: spoken),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: <Widget>[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          child: SizedBox(
                            width: 136,
                            child: Image.memory(
                              widget.photo,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              boxShadow: AppColors.cardShadows,
                              color: AppTone.card,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                14,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    name,
                                    style: AppText.listTitle.copyWith(
                                      fontSize: 16,
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    scientific,
                                    style: AppText.listTitle.copyWith(
                                      fontSize: 15,
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _MatchBadge(label: match),
                                  const SizedBox(height: 8),
                                  _SeverityPill(
                                    label: severityLabel,
                                    color: severityFill,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    summary,
                    style: AppText.listTitle.copyWith(
                      fontWeight: AppTheme.regular,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    l10n.recommendedAction,
                    style: AppText.section.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  for (final PestAdvice action in actions) ...<Widget>[
                    _ActionRow(title: action.title, detail: action.detail),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 6),
                  _SeverityNote(label: banner, low: lowSeverity),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                children: <Widget>[
                  AppButton(
                    label: _saved ? l10n.savedToHistory : l10n.saveToHistory,
                    radius: 12,
                    onPressed: _saved || _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    final String name = widget.result.commonName.isEmpty
        ? l10n.podBorerName
        : widget.result.commonName;
    final String note =
        '${l10n.pestId}: $name · ${l10n.matchPercent(widget.result.confidencePercent)}';
    final SaveResult outcome = await ref
        .read(offlineSyncProvider)
        .saveFarmNote(note);
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
      _saved = outcome == SaveResult.saved;
    });
  }
}

class _MatchBadge extends StatelessWidget {
  const _MatchBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        boxShadow: AppColors.cardShadows,
        color: AppColors.buttonFill,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Text(
          label,
          style: AppText.listSubtitle.copyWith(
            color: AppColors.onFilled,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _SeverityPill extends StatelessWidget {
  const _SeverityPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Text(
          label,
          style: AppText.listSubtitle.copyWith(
            color: AppColors.onFilled,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.title, this.detail});

  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: AppColors.cardShadows,
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.serviceOption,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: 40,
                child: Icon(Icons.check, color: AppColors.greenText, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: AppText.listTitle),
                  if (detail != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(detail!, style: AppText.listSubtitle),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeverityNote extends StatelessWidget {
  const _SeverityNote({required this.label, required this.low});

  final String label;
  final bool low;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: low ? AppColors.serviceOption : AppColors.warningFill,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.info_outline,
              color: low ? AppColors.greenText : const Color(0xFFE09A3E),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppText.listTitle.copyWith(
                  color: low ? AppColors.greenText : AppTone.ink,
                  fontWeight: AppTheme.regular,
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
