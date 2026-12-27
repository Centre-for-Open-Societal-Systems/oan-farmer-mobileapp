import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/network/api_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/busy_overlay.dart';
import '../../../core/widgets/light_app_bar.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/local_account.dart';
import '../data/consent_api.dart';
import 'consent_details_page.dart';
import 'credit_information_page.dart';

class ApprovedConsentPage extends ConsumerStatefulWidget {
  const ApprovedConsentPage({
    super.key,
    required this.approval,
    required this.productId,
    this.applicantName = '',
    this.applicantPhone = '',
    this.faydaId = '',
    this.farmerImage = '',
  });

  final ConsentApproval approval;
  final String productId;
  final String applicantName;
  final String applicantPhone;
  final String faydaId;
  final String farmerImage;

  @override
  ConsumerState<ApprovedConsentPage> createState() =>
      _ApprovedConsentPageState();
}

class _ApprovedConsentPageState extends ConsumerState<ApprovedConsentPage> {
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ConsentApproval approval = widget.approval;
    return BusyOverlay(
      busy: _busy,
      child: Scaffold(
        backgroundColor: pageBackground(context),
        body: Column(
          children: <Widget>[
            LightAppBar(title: l10n.approvedConsent),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: <Widget>[
                  Text(l10n.approvedConsent, style: AppText.section),
                  const SizedBox(height: 8),
                  Text(l10n.approvedConsentBody, style: AppText.listSubtitle),
                  const SizedBox(height: 16),
                  ConsentApplicantCard(
                    l10n: l10n,
                    name: widget.applicantName,
                    phone: widget.applicantPhone,
                    faydaId: widget.faydaId,
                    image: widget.farmerImage,
                    bordered: true,
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.consentPurpose.toUpperCase(), style: AppText.meta),
                  const SizedBox(height: 8),
                  _ValueWell(value: consentReasonLabel(approval.purpose)),
                  const SizedBox(height: 16),
                  Text(l10n.consentValid.toUpperCase(), style: AppText.meta),
                  const SizedBox(height: 8),
                  _ValueWell(value: _validityLabel(approval)),
                  const SizedBox(height: 20),
                  Text(
                    l10n.registryDataCover.toUpperCase(),
                    style: AppText.meta,
                  ),
                  const SizedBox(height: 8),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.greenBackground,
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: <Widget>[
                          for (final String group in _groups(approval.scopes))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _ScopeGroup(
                                title: group,
                                labels: <String>[
                                  for (final String scope in approval.scopes)
                                    if (consentFieldGroup(scope) == group)
                                      consentFieldLabel(scope),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        height: 1.2,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  AppButton(
                    label: l10n.fetchFarmerData,
                    onPressed: _busy ? null : _fetch,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _fetch() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final ConsentApi api = ConsentApi(ref.read(apiClientProvider));
    await ref
        .read(accountStoreProvider)
        .keepSession(await api.refreshSession());
    final ApiResult posted = await api.fetchFarmerData(
      widget.approval.consentRequest,
    );
    if (!mounted) {
      return;
    }
    if (!posted.ok || !farmerDataPosted(posted.json)) {
      setState(() {
        _busy = false;
        _error = posted.message ?? l10n.farmerDataFailed;
      });
      return;
    }
    final ApiResult result = await api.basicProfile();
    if (!mounted) {
      return;
    }
    if (!result.ok || !farmerDataFetched(result.json)) {
      setState(() {
        _busy = false;
        _error = result.message ?? l10n.farmerDataFailed;
      });
      return;
    }
    setState(() => _busy = false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreditInformationPage(
          productId: widget.productId,
          consentRequest: widget.approval.consentRequest,
        ),
      ),
    );
  }
}

List<String> _groups(List<String> scopes) {
  final List<String> groups = <String>[];
  for (final String scope in scopes) {
    final String group = consentFieldGroup(scope);
    if (!groups.contains(group)) {
      groups.add(group);
    }
  }
  return groups;
}

String _validityLabel(ConsentApproval approval) {
  final String from = _displayDate(approval.validityFrom);
  final String to = _displayDate(approval.validityTo);
  if (from.isEmpty && to.isEmpty) {
    return '';
  }
  if (from.isEmpty) {
    return to;
  }
  if (to.isEmpty) {
    return from;
  }
  return '$from to $to';
}

String _displayDate(String raw) {
  final String value = raw.trim();
  if (value.length < 10) {
    return value;
  }
  final String year = value.substring(0, 4);
  final String month = value.substring(5, 7);
  final String day = value.substring(8, 10);
  if (int.tryParse(year) == null ||
      int.tryParse(month) == null ||
      int.tryParse(day) == null) {
    return value;
  }
  return '$day-$month-$year';
}

class _ValueWell extends StatelessWidget {
  const _ValueWell({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.statusFill,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Text(value, style: AppText.listTitle),
        ),
      ),
    );
  }
}

class _ScopeGroup extends StatelessWidget {
  const _ScopeGroup({required this.title, required this.labels});

  final String title;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: AppColors.buttonBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title.toUpperCase(), style: AppText.meta),
            const SizedBox(height: 6),
            for (final String label in labels)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.check_box,
                      color: AppColors.buttonFill,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(label, style: AppText.listTitle)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
