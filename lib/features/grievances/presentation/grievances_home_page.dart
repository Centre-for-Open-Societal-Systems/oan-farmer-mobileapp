import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/constants/app_images.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/busy_overlay.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/chip_strip.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/local_account.dart';
import '../application/grievance_list.dart';
import '../data/grievance_api.dart';
import '../data/grievance_catalog.dart';
import 'grievance_detail_page.dart';
import 'grievance_status_pill.dart';
import 'submit_grievance_page.dart';
import 'track_grievance_page.dart';

class GrievancesHomePage extends ConsumerStatefulWidget {
  const GrievancesHomePage({super.key});

  @override
  ConsumerState<GrievancesHomePage> createState() => _GrievancesHomePageState();
}

class _GrievancesHomePageState extends ConsumerState<GrievancesHomePage> {
  int _filter = 0;
  bool _loaded = false;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    if (!mounted) {
      return;
    }
    final bool online = await ref.read(connectivityPortProvider).isOnline;
    if (online && mounted) {
      await ref.read(grievanceListProvider.notifier).reload();
    }
    if (mounted) {
      setState(() => _loaded = true);
    }
  }

  Future<void> _submit() async {
    if (_opening) {
      return;
    }
    setState(() => _opening = true);
    GrievanceOptions? options;
    if (await ref.read(connectivityPortProvider).isOnline) {
      final GrievanceApi api = GrievanceApi(ref.read(apiClientProvider));
      try {
        await ref.read(accountStoreProvider).keepSession(await api.refresh());
      } on Object {
        // The options request still runs with the current session.
      }
      try {
        options = optionsFromResponse((await api.options()).json);
      } on Object {
        options = null;
      }
    }
    if (!mounted) {
      return;
    }
    setState(() => _opening = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubmitGrievancePage(options: options),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String filter = grievanceFilters[_filter];
    final List<GrievanceRecord> all = ref.watch(grievanceListProvider);
    final List<GrievanceRecord> items = <GrievanceRecord>[
      for (final GrievanceRecord item in all)
        if (grievanceMatches(item.statusId, filter)) item,
    ];
    if (!_loaded && all.isEmpty) {
      return BusyOverlay(
        busy: _opening,
        child: Scaffold(
          backgroundColor: pageBackground(context),
          body: Column(
            children: <Widget>[
              ScreenAppBar(
                title: l10n.grievances,
                spoken: <String>[
                  l10n.grievances,
                  l10n.grievanceHelpTitle,
                  l10n.loadingEllipsis,
                ].join('. '),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: <Widget>[
                    Center(
                      child: Image.asset(
                        AppImages.megaphone,
                        width: 62,
                        height: 62,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.grievanceHelpTitle,
                      textAlign: TextAlign.center,
                      style: AppText.pageTitle.copyWith(
                        fontSize: 26,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.grievanceHelpBody,
                      textAlign: TextAlign.center,
                      style: AppText.listSubtitle.copyWith(
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _GrievanceShimmer(key: Key('grievance-list-shimmer')),
                    const SizedBox(height: 16),
                    AppButton(
                      label: l10n.submitGrievance,
                      radius: 12,
                      trailing: Icons.add,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 12),
                    AppButton.secondary(
                      label: l10n.trackGrievance,
                      radius: 12,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const TrackGrievancePage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (all.isEmpty) {
      return BusyOverlay(
        busy: _opening,
        child: Scaffold(
          backgroundColor: pageBackground(context),
          body: Column(
            children: <Widget>[
              ScreenAppBar(
                title: l10n.grievances,
                spoken: l10n.noGrievancesYet,
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: EmptyState(
                      icon: Icons.campaign_outlined,
                      image: AppImages.megaphone,
                      iconBackground: AppColors.surface,
                      title: l10n.noGrievancesYet,
                      message: l10n.noGrievancesMessage,
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: AppButton(
                    label: l10n.submitGrievance,
                    radius: 12,
                    trailing: Icons.add,
                    onPressed: _submit,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return BusyOverlay(
      busy: _opening,
      child: Scaffold(
        backgroundColor: pageBackground(context),
        body: Column(
          children: <Widget>[
            ScreenAppBar(
              title: l10n.grievances,
              spoken: <String>[
                l10n.grievances,
                l10n.grievanceHelpTitle,
                l10n.grievanceHelpBody,
                l10n.submitGrievance,
                l10n.trackGrievance,
              ].join('. '),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                children: <Widget>[
                  Center(
                    child: Image.asset(
                      AppImages.megaphone,
                      width: 62,
                      height: 62,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.grievanceHelpTitle,
                    textAlign: TextAlign.center,
                    style: AppText.pageTitle.copyWith(
                      fontSize: 26,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.grievanceHelpBody,
                    textAlign: TextAlign.center,
                    style: AppText.listSubtitle.copyWith(
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ChipStrip(
                    padding: EdgeInsets.zero,
                    bordered: false,
                    labels: <String>[
                      for (final String id in grievanceFilters)
                        grievanceFilterLabel(l10n, id),
                    ],
                    selectedIndex: _filter,
                    onSelected: (int index) => setState(() => _filter = index),
                  ),
                  const SizedBox(height: 12),
                  for (final GrievanceRecord item in items) ...<Widget>[
                    MenuRow(
                      icon: grievanceIcon(item.categoryId),
                      image: AppImages.megaphone,
                      iconBackground: AppColors.serviceOption,
                      circularIcon: true,
                      radius: 12,
                      label: grievanceTitle(l10n, item),
                      subtitle:
                          '${grievanceCategoryName(l10n, item.categoryId)} · ${grievanceTypeName(l10n, item.typeId)}',
                      subtitleMaxLines: 1,
                      trailing: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: GrievanceStatusPill(
                          statusId: item.statusId,
                          emphasize: false,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => GrievanceDetailPage(id: item.id),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 6),
                  AppButton(
                    label: l10n.submitGrievance,
                    radius: 12,
                    trailing: Icons.add,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 12),
                  AppButton.secondary(
                    label: l10n.trackGrievance,
                    radius: 12,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TrackGrievancePage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder rows shown until the grievance list returns.
class _GrievanceShimmer extends StatefulWidget {
  const _GrievanceShimmer({super.key});

  @override
  State<_GrievanceShimmer> createState() => _GrievanceShimmerState();
}

class _GrievanceShimmerState extends State<_GrievanceShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _motion,
      builder: (BuildContext context, Widget? child) {
        return Column(
          children: <Widget>[
            for (int index = 0; index < 5; index++) ...<Widget>[
              _ShimmerRow(progress: _motion.value),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _ShimmerRow extends StatelessWidget {
  const _ShimmerRow({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: <Widget>[
            _ShimmerBlock(
              progress: progress,
              width: 40,
              height: 40,
              radius: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _ShimmerBlock(progress: progress, height: 14, width: 168),
                  const SizedBox(height: 8),
                  _ShimmerBlock(progress: progress, height: 12, width: 112),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _ShimmerBlock(
              progress: progress,
              width: 72,
              height: 24,
              radius: 12,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShimmerBlock extends StatelessWidget {
  const _ShimmerBlock({
    required this.progress,
    required this.height,
    this.width,
    this.radius = 6,
  });

  final double progress;
  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final double slide = (progress * 2) - 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        gradient: LinearGradient(
          begin: Alignment(slide - 1, 0),
          end: Alignment(slide + 1, 0),
          colors: const <Color>[
            AppColors.statusFill,
            AppColors.serviceBackground,
            AppColors.statusFill,
          ],
        ),
      ),
      child: SizedBox(width: width, height: height),
    );
  }
}
