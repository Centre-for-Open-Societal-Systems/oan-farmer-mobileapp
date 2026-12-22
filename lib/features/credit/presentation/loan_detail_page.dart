import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/network/api_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/busy_overlay.dart';
import '../../../core/widgets/light_app_bar.dart';
import '../../../core/widgets/notice_banner.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/fayda_id.dart';
import '../../auth/data/local_account.dart';
import '../../profile/data/profile_api.dart';
import '../application/credit_consent.dart';
import '../data/catalog_api.dart';
import '../data/consent_api.dart';
import '../data/consent_form_picker.dart';
import '../data/credit_catalog.dart';
import 'consent_details_page.dart';
import 'consent_otp_page.dart';
import 'credit_information_page.dart';

class LoanDetailPage extends ConsumerStatefulWidget {
  const LoanDetailPage({
    super.key,
    required this.productId,
    this.product,
    this.reasons = const <ConsentReason>[],
    this.fields = const <ConsentField>[],
  });

  final String productId;
  final LoanProduct? product;
  final List<ConsentReason> reasons;
  final List<ConsentField> fields;

  @override
  ConsumerState<LoanDetailPage> createState() => _LoanDetailPageState();
}

class _LoanDetailPageState extends ConsumerState<LoanDetailPage> {
  late final TextEditingController _fayda;
  bool _busy = false;
  bool _loading = true;
  ConsentFarmer? _farmer;
  LoanProduct? _product;
  List<ConsentReason> _reasons = const <ConsentReason>[];
  List<ConsentField> _fields = const <ConsentField>[];
  final Set<int> _selectedFields = <int>{};
  int? _reasonId;
  String _type = 'specific';
  String _duration = 'month1';
  ConsentFormFile? _form;
  ConsentApproval? _approval;
  bool _farmerDataReady = false;
  String? _faydaError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fayda = TextEditingController();
    _fayda.addListener(_onFaydaEdited);
    _product = widget.product ?? loanById(widget.productId);
    _reasons = widget.reasons;
    _fields = widget.fields;
    _reasonId = _reasons.isEmpty ? null : _reasons.first.id;
    _selectedFields.addAll(_fields.map((ConsentField field) => field.id));
    _loading = widget.reasons.isEmpty || widget.fields.isEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefillFayda();
      if (_loading) {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _fayda.removeListener(_onFaydaEdited);
    _fayda.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final LoanProduct fallback = loanById(widget.productId) ?? defaultLoan();
    final CatalogApi catalog = CatalogApi(ref.read(apiClientProvider));
    final ConsentApi consent = ConsentApi(ref.read(apiClientProvider));
    final ApiResult productResult = await catalog.product(widget.productId);
    final ApiResult reasonsResult = await consent.reasons();
    final ApiResult fieldsResult = await consent.allowedFields();
    if (!mounted) {
      return;
    }
    final LoanProduct? remote = productFromDetail(productResult.json);
    if (remote != null) {
      rememberLoanOffers(<LoanProduct>[remote, ...loanProducts]);
    }
    final List<ConsentReason> reasons = reasonsFromConsent(reasonsResult.json);
    final List<ConsentField> fields = fieldsFromConsent(fieldsResult.json);
    setState(() {
      _loading = false;
      _product = remote ?? fallback;
      _reasons = reasons;
      _fields = fields;
      _reasonId = reasons.isEmpty ? null : reasons.first.id;
      _selectedFields
        ..clear()
        ..addAll(fields.map((ConsentField field) => field.id));
    });
  }

  Future<void> _prefillFayda() async {
    if (_fayda.text.trim().isNotEmpty) {
      return;
    }
    final AccountStore store = ref.read(accountStoreProvider);
    final LocalAccount? account = await store.read();
    String fayda = account?.faydaId.trim() ?? '';
    if (fayda.isEmpty && account != null) {
      fayda = faydaIdFromRaw(account.serverBody);
      if (fayda.isEmpty) {
        fayda = faydaIdFromRaw(account.authToken);
      }
      if (fayda.isEmpty) {
        fayda = faydaIdFromRaw(account.token);
      }
    }
    if (fayda.isEmpty) {
      fayda = await _fetchFayda();
    }
    if (!mounted || fayda.isEmpty || _fayda.text.trim().isNotEmpty) {
      return;
    }
    _fayda.text = fayda;
    if (account != null && account.faydaId != fayda) {
      await store.save(account.copyWith(faydaId: fayda));
    }
  }

  Future<String> _fetchFayda() async {
    final ApiClient client = ref.read(apiClientProvider);
    final ProfileApi profile = ProfileApi(client);
    try {
      final String fromProfile = faydaIdFrom((await profile.load()).json);
      if (fromProfile.isNotEmpty) {
        return fromProfile;
      }
    } on Object {
      // Credit still opens when the profile call fails.
    }
    try {
      final String fromMe = faydaIdFrom(
        (await client.get(
          ApiEndpoints.authMe,
          baseUrl: ApiEndpoints.iamBaseUrl,
        )).json,
      );
      if (fromMe.isNotEmpty) {
        return fromMe;
      }
    } on Object {
      // The saved login payload is enough when `/v1/auth/me` is unavailable.
    }
    return '';
  }

  void _onFaydaEdited() {
    if (!mounted || (_farmer == null && _faydaError == null)) {
      return;
    }
    setState(() {
      _farmer = null;
      _faydaError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final LoanProduct product =
        _product ?? loanById(widget.productId) ?? defaultLoan();
    final bool blocked =
        product.needsIncomeConsent && !ref.watch(incomeConsentProvider);
    final ConsentReason? reason = _selectedReason;
    final bool canSubmit =
        !blocked &&
        !_busy &&
        !_loading &&
        reason != null &&
        _selectedFields.isNotEmpty;

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: BusyOverlay(
        busy: _busy || _loading,
        child: Scaffold(
          backgroundColor: pageBackground(context),
          body: Column(
            children: <Widget>[
              LightAppBar(title: product.name),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _ProductCard(product: product, l10n: l10n),
                      const SizedBox(height: 12),
                      if (_approval == null)
                        _consentForm(
                          l10n: l10n,
                          reason: reason,
                          canSubmit: canSubmit,
                        )
                      else if (!_farmerDataReady)
                        _approvedPending(l10n)
                      else
                        _consentActive(l10n),
                      if (_approval == null && blocked) ...<Widget>[
                        const SizedBox(height: 12),
                        NoticeBanner(
                          data: NoticeBannerData(
                            icon: Icons.info_outline,
                            label: l10n.incomeConsentBanner,
                            background: AppColors.warningFill,
                            foreground: AppColors.warningText,
                          ),
                        ),
                      ],
                      if (_approval == null) ...<Widget>[
                        const SizedBox(height: 12),
                        NoticeBanner(
                          data: NoticeBannerData(
                            icon: Icons.info_outline,
                            label: l10n.consentRequiredBanner,
                            background: AppColors.warningFill,
                            foreground: AppColors.warningText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _consentForm({
    required AppLocalizations l10n,
    required ConsentReason? reason,
    required bool canSubmit,
  }) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.shield_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l10n.consentManagement, style: AppText.section),
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.buttonBorder),
          Text('${l10n.faydaNationalId} *', style: AppText.listTitle),
          const SizedBox(height: 8),
          _faydaField(l10n),
          if (_faydaError != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _faydaError!,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12,
                height: 1.2,
              ),
            ),
          ],
          if (_farmer != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _matchedLabel(l10n),
              style: AppText.listSubtitle.copyWith(
                color: AppColors.greenText,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(l10n.consentSelection, style: AppText.section),
          const SizedBox(height: 4),
          Text(l10n.consentSelectionHint, style: AppText.listSubtitle),
          const SizedBox(height: 16),
          PickerField(
            label: l10n.consentReason,
            hint: l10n.selectReason,
            value: reason == null ? null : consentReasonLabel(reason.name),
            trailing: Icons.keyboard_arrow_down,
            onTap: _reasons.isEmpty ? null : _pickReason,
          ),
          const SizedBox(height: 16),
          Text(l10n.consentType, style: AppText.listTitle),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _TypeCard(
                  title: l10n.specificConsent,
                  subtitle: l10n.specificConsentHint,
                  selected: _type == 'specific',
                  onTap: () => setState(() => _type = 'specific'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TypeCard(
                  title: l10n.baselineConsent,
                  subtitle: l10n.baselineConsentHint,
                  selected: _type == 'baseline',
                  onTap: () => setState(() => _type = 'baseline'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.signedConsentPdfOptional, style: AppText.listTitle),
          const SizedBox(height: 8),
          _PdfWell(
            label: _form == null ? l10n.uploadSignedConsentPdf : _form!.name,
            attached: _form != null,
            onTap: _busy ? () {} : _pickPdf,
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.permittedRegistryData,
                  style: AppText.listTitle,
                ),
              ),
              GestureDetector(
                onTap: _fields.isEmpty ? null : _toggleAllFields,
                child: Text(
                  _allOptionalSelected ? l10n.deselectAll : l10n.selectAll,
                  style: AppText.listTitle.copyWith(color: AppColors.greenText),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.statusFill,
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              border: Border.all(color: AppColors.buttonBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final String group in _fieldGroups) ...<Widget>[
                    Text(group.toUpperCase(), style: AppText.meta),
                    const SizedBox(height: 8),
                    _FieldGrid(
                      fields: <ConsentField>[
                        for (final ConsentField field in _fields)
                          if (consentFieldGroup(field.name) == group) field,
                      ],
                      selected: _selectedFields,
                      requiredLabel: l10n.requiredField,
                      onChanged: _setField,
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.consentDuration, style: AppText.listTitle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String id in consentDurations)
                _DurationChip(
                  label: consentDurationLabel(l10n, id),
                  selected: _duration == id,
                  onTap: () => setState(() => _duration = id),
                ),
            ],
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
            label: l10n.submitRequestOtp,
            onPressed: canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }

  Widget _approvedPending(AppLocalizations l10n) {
    final ConsentApproval approval = _approval!;
    final ConsentFarmer? farmer = _farmer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.shield_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l10n.consentManagement, style: AppText.section),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: StatusPill(
                  label: l10n.consentApprovedPending,
                  background: AppColors.warningFill,
                  foreground: AppColors.warningText,
                ),
              ),
              const Divider(height: 24, color: AppColors.buttonBorder),
              Text('${l10n.faydaNationalId} *', style: AppText.listTitle),
              const SizedBox(height: 8),
              _LockedFayda(
                value: _fayda.text.trim(),
                status: l10n.consentApproved,
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.check_circle,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.consentApprovedFetch,
                      style: AppText.listSubtitle.copyWith(
                        color: AppColors.greenText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(l10n.needDifferentId, style: AppText.listSubtitle),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: _OutlineAction(
                  label: l10n.restartVerification,
                  onPressed: _busy ? null : _restartConsent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.approvedConsent, style: AppText.section),
              const SizedBox(height: 8),
              Text(l10n.approvedConsentBody, style: AppText.listSubtitle),
              const SizedBox(height: 16),
              ConsentApplicantCard(
                l10n: l10n,
                name: farmer?.name ?? '',
                phone: farmer?.phone ?? '',
                faydaId: _fayda.text.trim(),
                image: farmer?.image ?? '',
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
              Text(l10n.registryDataCover.toUpperCase(), style: AppText.meta),
              const SizedBox(height: 8),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.greenBackground,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: <Widget>[
                      for (final String group in _scopeGroups(approval.scopes))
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
                onPressed: _busy ? null : _fetchFarmerData,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _consentActive(AppLocalizations l10n) {
    final ConsentApproval approval = _approval!;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.shield_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l10n.consentManagement, style: AppText.section),
              ),
              StatusPill(
                label: l10n.consentActive,
                background: AppColors.creditFill,
                foreground: AppColors.greenText,
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.buttonBorder),
          Text('${l10n.faydaNationalId} *', style: AppText.listTitle),
          const SizedBox(height: 8),
          _LockedFayda(
            value: _fayda.text.trim(),
            status: l10n.faydaVerifiedShort,
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _showConsentDetails(l10n, approval),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l10n.viewConsentDetails,
                    style: AppText.listTitle.copyWith(
                      color: AppColors.greenText,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    l10n.consentProvidedOn(approval.validityFrom),
                    style: AppText.listSubtitle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.needUpdateConsent, style: AppText.listSubtitle),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: _OutlineAction(
              label: l10n.redoConsent,
              onPressed: _busy ? null : _restartConsent,
            ),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: l10n.continueConsent,
            onPressed: _busy ? null : _continueApplication,
          ),
        ],
      ),
    );
  }

  Widget _faydaField(AppLocalizations l10n) {
    return TextFormField(
      key: const Key('fayda-id-field'),
      controller: _fayda,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: const TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontFamilyFallback: AppTheme.fontFamilyFallback,
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.3,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.statusFill,
        hintText: l10n.faydaIdHint,
        hintStyle: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontFamilyFallback: AppTheme.fontFamilyFallback,
          color: AppColors.hint,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.3,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: _fieldBorder(BorderSide.none),
        enabledBorder: _fieldBorder(BorderSide.none),
        focusedBorder: _fieldBorder(const BorderSide(color: AppColors.primary)),
      ),
    );
  }

  String _matchedLabel(AppLocalizations l10n) {
    final ConsentFarmer farmer = _farmer!;
    if (farmer.phone.isEmpty) {
      return l10n.faydaMatchedName(farmer.name);
    }
    return l10n.faydaMatched(farmer.name, farmer.phone);
  }

  List<String> get _fieldGroups {
    final List<String> groups = <String>[];
    for (final ConsentField field in _fields) {
      final String group = consentFieldGroup(field.name);
      if (!groups.contains(group)) {
        groups.add(group);
      }
    }
    return groups;
  }

  ConsentReason? get _selectedReason {
    for (final ConsentReason reason in _reasons) {
      if (reason.id == _reasonId) {
        return reason;
      }
    }
    return null;
  }

  bool get _allOptionalSelected {
    for (final ConsentField field in _fields) {
      if (!consentFieldRequired(field.name) &&
          !_selectedFields.contains(field.id)) {
        return false;
      }
    }
    return _fields.isNotEmpty;
  }

  void _setField(int id, bool value) {
    ConsentField? field;
    for (final ConsentField row in _fields) {
      if (row.id == id) {
        field = row;
        break;
      }
    }
    if (field != null && consentFieldRequired(field.name)) {
      return;
    }
    setState(() {
      if (value) {
        _selectedFields.add(id);
      } else {
        _selectedFields.remove(id);
      }
    });
  }

  void _toggleAllFields() {
    setState(() {
      if (_allOptionalSelected) {
        _selectedFields.removeWhere((int id) {
          for (final ConsentField field in _fields) {
            if (field.id == id) {
              return !consentFieldRequired(field.name);
            }
          }
          return true;
        });
      } else {
        _selectedFields.addAll(_fields.map((ConsentField field) => field.id));
      }
    });
  }

  Future<void> _pickReason() async {
    final int? id = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) =>
            ConsentReasonPage(reasons: _reasons, selectedId: _reasonId),
      ),
    );
    if (!mounted || id == null) {
      return;
    }
    setState(() => _reasonId = id);
  }

  Future<void> _pickPdf() async {
    final ConsentFormFile? file = await ref
        .read(consentFormPickerProvider)
        .pickPdf();
    if (!mounted || file == null) {
      return;
    }
    setState(() {
      _form = file;
      _error = null;
    });
  }

  Future<void> _submit() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ConsentReason? reason = _selectedReason;
    final String faydaId = _fayda.text.trim();
    if (faydaId.isEmpty) {
      setState(() => _faydaError = l10n.faydaIdRequired);
      return;
    }
    if (reason == null || _selectedFields.isEmpty) {
      setState(() => _error = l10n.consentRequestFailed);
      return;
    }
    setState(() {
      _busy = true;
      _faydaError = null;
      _error = null;
    });
    final ConsentApi api = ConsentApi(ref.read(apiClientProvider));
    await ref
        .read(accountStoreProvider)
        .keepSession(await api.refreshSession());
    final ApiResult result = await api.requestConsent(
      faydaId: faydaId,
      consentType: _type,
      consentReasonId: reason.id,
      validityMonths: consentValidityMonths(_duration),
      allowedFieldIds: _selectedFields.toList()..sort(),
    );
    if (!mounted) {
      return;
    }
    final ConsentOtpChallenge? challenge = otpChallengeFromConsent(result.json);
    if (!result.ok || challenge == null) {
      setState(() {
        _busy = false;
        _error = result.message ?? l10n.consentRequestFailed;
      });
      return;
    }
    setState(() => _busy = false);
    final ConsentFarmer? farmer = _farmer;
    final ConsentApproval? approval = await Navigator.of(context)
        .push<ConsentApproval>(
          MaterialPageRoute<ConsentApproval>(
            builder: (_) => ConsentOtpPage(
              consentRequest: challenge.consentRequest,
              maskedPhone: challenge.maskedPhone,
              productId: widget.productId,
              applicantName: farmer?.name ?? '',
              applicantPhone: farmer?.phone ?? '',
              faydaId: faydaId,
              farmerImage: farmer?.image ?? '',
            ),
          ),
        );
    if (!mounted || approval == null) {
      return;
    }
    setState(() {
      _approval = approval;
      _farmerDataReady = false;
      _error = null;
    });
  }

  void _restartConsent() {
    setState(() {
      _approval = null;
      _farmerDataReady = false;
      _error = null;
    });
  }

  Future<void> _fetchFarmerData() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ConsentApproval? approval = _approval;
    if (approval == null) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ConsentApi api = ConsentApi(ref.read(apiClientProvider));
    await ref
        .read(accountStoreProvider)
        .keepSession(await api.refreshSession());
    final ApiResult posted = await api.fetchFarmerData(approval.consentRequest);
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
    setState(() {
      _busy = false;
      _farmerDataReady = true;
    });
  }

  void _continueApplication() {
    final ConsentApproval? approval = _approval;
    if (approval == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreditInformationPage(
          productId: widget.productId,
          consentRequest: approval.consentRequest,
        ),
      ),
    );
  }

  Future<void> _showConsentDetails(
    AppLocalizations l10n,
    ConsentApproval approval,
  ) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return _ConsentDetailsDialog(l10n: l10n, approval: approval);
      },
    );
  }
}

OutlineInputBorder _fieldBorder(BorderSide side) {
  return OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(12)),
    borderSide: side,
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.l10n});

  final LoanProduct product;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final String amount = product.amount.contains('ETB')
        ? product.amount
        : '${product.amount} ETB';
    return Column(
      children: <Widget>[
        _Panel(
          child: Column(
            children: <Widget>[
              _DetailRow(label: l10n.loanAmount, value: amount),
              _DetailRow(label: l10n.loanInterest, value: product.interest),
              _DetailRow(label: l10n.loanTenure, value: product.tenure),
              _DetailRow(
                label: l10n.loanProvider,
                value: product.bank.isEmpty ? l10n.loanBank : product.bank,
              ),
              _DetailRow(
                label: l10n.loanCategory,
                value: _categoryLabel(l10n, product.categoryId),
              ),
            ],
          ),
        ),
        if (product.hasCropRegistry || product.hasLandRegistry) ...<Widget>[
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              if (product.hasCropRegistry)
                Expanded(child: _RegistryButton(label: l10n.cropRegistryLabel)),
              if (product.hasCropRegistry && product.hasLandRegistry)
                const SizedBox(width: 8),
              if (product.hasLandRegistry)
                Expanded(child: _RegistryButton(label: l10n.landRegistryLabel)),
            ],
          ),
        ],
      ],
    );
  }
}

String _categoryLabel(AppLocalizations l10n, String categoryId) {
  return switch (categoryId) {
    'input' => l10n.inputLoanCategory,
    'livestock' => l10n.livestockLoanCategory,
    _ => l10n.seedLoanCategory,
  };
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: AppText.listSubtitle)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppText.listTitle,
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistryButton extends StatelessWidget {
  const _RegistryButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: AppColors.buttonBorder),
      ),
      child: SizedBox(
        height: 48,
        child: Center(
          child: Text(
            label,
            style: AppText.listTitle.copyWith(color: AppColors.body),
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? AppColors.greenBackground : AppTone.card,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.buttonBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppText.listTitle),
              const SizedBox(height: 4),
              Text(subtitle, style: AppText.listSubtitle),
            ],
          ),
        ),
      ),
    );
  }
}

class _PdfWell extends StatelessWidget {
  const _PdfWell({
    required this.label,
    required this.attached,
    required this.onTap,
  });

  final String label;
  final bool attached;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.statusFill,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          border: Border.all(color: AppColors.buttonBorder),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 112,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                attached ? Icons.check_circle_outline : Icons.folder_outlined,
                color: AppColors.body,
                size: 28,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppText.listSubtitle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldGrid extends StatelessWidget {
  const _FieldGrid({
    required this.fields,
    required this.selected,
    required this.requiredLabel,
    required this.onChanged,
  });

  final List<ConsentField> fields;
  final Set<int> selected;
  final String requiredLabel;
  final void Function(int id, bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 4,
          children: <Widget>[
            for (final ConsentField field in fields)
              SizedBox(
                width: width,
                child: _FieldCheck(
                  label: consentFieldLabel(field.name),
                  requiredField: consentFieldRequired(field.name),
                  requiredLabel: requiredLabel,
                  value:
                      consentFieldRequired(field.name) ||
                      selected.contains(field.id),
                  onChanged: consentFieldRequired(field.name)
                      ? null
                      : (bool value) => onChanged(field.id, value),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FieldCheck extends StatelessWidget {
  const _FieldCheck({
    required this.label,
    required this.requiredField,
    required this.requiredLabel,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool requiredField;
  final String requiredLabel;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final Color textColor = requiredField ? AppColors.body : AppTone.ink;
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Row(
        children: <Widget>[
          Checkbox(
            value: value,
            activeColor: AppColors.buttonFill,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            onChanged: onChanged == null
                ? null
                : (bool? next) => onChanged!(next ?? false),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: label,
                style: AppText.listTitle.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
                children: <InlineSpan>[
                  if (requiredField)
                    TextSpan(
                      text: ' ($requiredLabel)',
                      style: AppText.listSubtitle.copyWith(fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DurationChip extends StatelessWidget {
  const _DurationChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? AppColors.greenBackground : AppTone.card,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.buttonBorder,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            style: AppText.listTitle.copyWith(
              color: selected ? AppColors.greenText : AppTone.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: AppColors.cardShadows,
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _LockedFayda extends StatelessWidget {
  const _LockedFayda({required this.value, required this.status});

  final String value;
  final String status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.statusFill,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: AppColors.buttonBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(value, style: AppText.listTitle)),
            const Icon(Icons.check_circle, color: AppColors.primary, size: 18),
            const SizedBox(width: 6),
            Text(
              status,
              style: AppText.listTitle.copyWith(color: AppColors.greenText),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.refresh, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        backgroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }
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

class _ConsentDetailsDialog extends StatelessWidget {
  const _ConsentDetailsDialog({required this.l10n, required this.approval});

  final AppLocalizations l10n;
  final ConsentApproval approval;

  @override
  Widget build(BuildContext context) {
    final String range = _isoRange(approval);
    return Dialog(
      backgroundColor: AppTone.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 640),
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(l10n.consentDetails, style: AppText.section),
                        const SizedBox(height: 4),
                        Text(
                          l10n.consentDetailsValid(range),
                          style: AppText.listSubtitle,
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.buttonBorder),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: <Widget>[
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.statusFill,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.consentPurpose.toUpperCase(),
                            style: AppText.meta,
                          ),
                          const SizedBox(height: 4),
                          Text(approval.purpose, style: AppText.listTitle),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.dataSharedConsent, style: AppText.listTitle),
                  const SizedBox(height: 12),
                  for (final String scope in approval.scopes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.greenBackground,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          border: Border.all(color: AppColors.buttonBorder),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(scope, style: AppText.listTitle),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.buttonBorder),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.closeAction),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<String> _scopeGroups(List<String> scopes) {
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

String _isoRange(ConsentApproval approval) {
  final String from = approval.validityFrom.trim();
  final String to = approval.validityTo.trim();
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
