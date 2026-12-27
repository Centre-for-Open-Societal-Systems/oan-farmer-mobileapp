import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/network/api_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/add_photo_well.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/busy_overlay.dart';
import '../../../core/widgets/light_app_bar.dart';
import '../../../core/widgets/option_row.dart';
import '../../../core/widgets/picker_field.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/local_account.dart';
import '../../profile/application/remote_profile.dart';
import '../application/grievance_list.dart';
import '../data/grievance_api.dart';
import '../data/grievance_catalog.dart';
import '../data/grievance_files.dart';
import 'grievance_pickers.dart';
import 'grievance_voice_note.dart';

class SubmitGrievancePage extends ConsumerStatefulWidget {
  const SubmitGrievancePage({super.key, this.options});

  final GrievanceOptions? options;

  @override
  ConsumerState<SubmitGrievancePage> createState() =>
      _SubmitGrievancePageState();
}

class _SubmitGrievancePageState extends ConsumerState<SubmitGrievancePage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _fayda = TextEditingController();
  final TextEditingController _phoneField = TextEditingController();
  final TextEditingController _emailField = TextEditingController();
  final TextEditingController _organisation = TextEditingController();
  final TextEditingController _registration = TextEditingController();
  final TextEditingController _representative = TextEditingController();
  final TextEditingController _members = TextEditingController();
  final TextEditingController _office = TextEditingController();
  final TextEditingController _adminZone = TextEditingController();
  final TextEditingController _official = TextEditingController();
  final TextEditingController _provider = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _outcome = TextEditingController();
  int _step = 0;
  String _submitter = 'farmer';
  String _channel = 'mobile';
  String _category = 'Credit';
  String _type = 'GTYPE-00981';
  String _region = 'addis';
  List<AdminArea> _regions = const <AdminArea>[];
  List<AdminArea> _zones = const <AdminArea>[];
  List<AdminArea> _woredas = const <AdminArea>[];
  List<AdminArea> _kebeles = const <AdminArea>[];
  List<ServiceProvider> _providers = const <ServiceProvider>[];
  bool _providersLoaded = false;
  bool _providersLoading = false;
  bool _providerOpen = false;
  final FocusNode _providerFocus = FocusNode();
  final String _clientUuid = _newClientUuid();
  GrievanceOptions? _options;
  bool _busy = false;
  String _error = '';
  String _zone = '';
  String _woreda = 'akaki';
  String _kebele = 'kebele01';
  bool _anonymous = false;
  bool _contact = true;
  bool _consent = false;
  bool _showFayda = true;
  bool _revealFayda = false;
  bool _phoneDirty = false;
  bool _applyingContact = false;
  String _evidenceName = '';
  Uint8List? _evidenceBytes;
  Uint8List? _voiceBytes;
  int _voiceSeconds = 0;
  String _voiceName = '';
  DateTime? _voiceRecordedAt;

  bool get _hasVoice => _voiceBytes != null && _voiceBytes!.isNotEmpty;

  bool get _remote => _regions.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _options = widget.options;
    _provider.addListener(_onProviderChanged);
    _providerFocus.addListener(_onProviderFocus);
    _fayda.addListener(_onProviderChanged);
    _phoneField.addListener(_onPhoneEdited);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyProfileContacts();
      final GrievanceOptions? options = _options;
      if (options != null) {
        setState(() => _applyOptions(options));
      }
    });
  }

  void _onPhoneEdited() {
    if (!_applyingContact) {
      _phoneDirty = true;
    }
  }

  void _applyProfileContacts() {
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String phone =
        ref.read(remoteProfileProvider).value?.profile?.phone.trim() ?? '';
    _syncContact(
      _phoneField,
      phone.isEmpty ? l10n.grievancePhoneSample : phone,
      _phoneDirty,
    );
  }

  void _syncContact(
    TextEditingController controller,
    String value,
    bool dirty,
  ) {
    if (dirty || controller.text == value) {
      return;
    }
    _applyingContact = true;
    controller.text = value;
    _applyingContact = false;
  }

  void _onProviderChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onProviderFocus() {
    if (_providerFocus.hasFocus) {
      _openProviders();
    }
  }

  Future<void> _openProviders() async {
    if (!_providerOpen && mounted) {
      setState(() => _providerOpen = true);
    }
    if (_providersLoaded || _providersLoading) {
      return;
    }
    _providersLoading = true;
    final List<ServiceProvider>? providers = await _loadProviders();
    _providersLoading = false;
    if (!mounted || providers == null) {
      return;
    }
    setState(() {
      _providers = providers;
      _providersLoaded = true;
      _providerOpen = true;
    });
  }

  void _chooseProvider(ServiceProvider provider) {
    _provider.text = provider.name;
    setState(() => _providerOpen = false);
    _providerFocus.unfocus();
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);
    _providerFocus.removeListener(_onProviderFocus);
    _providerFocus.dispose();
    _fayda.removeListener(_onProviderChanged);
    _phoneField.removeListener(_onPhoneEdited);
    _name.dispose();
    _fayda.dispose();
    _phoneField.dispose();
    _emailField.dispose();
    _organisation.dispose();
    _registration.dispose();
    _representative.dispose();
    _members.dispose();
    _office.dispose();
    _adminZone.dispose();
    _official.dispose();
    _provider.dispose();
    _description.dispose();
    _outcome.dispose();
    super.dispose();
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _error = '';
      _step -= 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    ref.listen(remoteProfileProvider, (Object? previous, Object? next) {
      _applyProfileContacts();
    });
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          setState(() {
            _error = '';
            _step -= 1;
          });
        }
      },
      child: BusyOverlay(
        busy: _busy,
        child: Scaffold(
          backgroundColor: pageBackground(context),
          body: Column(
            children: <Widget>[
              LightAppBar(
                title: l10n.submitGrievanceTitle,
                showReadScreen: false,
                onBack: _back,
              ),
              Expanded(
                child: ListView(
                  key: ValueKey<int>(_step),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: <Widget>[
                    _Steps(step: _step, l10n: l10n, onSelect: _goToStep),
                    const SizedBox(height: 20),
                    if (_step == 0) ..._identity(l10n),
                    if (_step == 1) ..._details(l10n),
                    if (_step == 2) ..._review(l10n),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _identity(AppLocalizations l10n) {
    return <Widget>[
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldSubmitterType,
        hint: '',
        value: grievanceSubmitterName(l10n, _submitter),
        onTap: () => _pickSubmitter(context),
      ),
      const SizedBox(height: 14),
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldChannel,
        hint: '',
        value: grievanceChannelName(l10n, _channel),
        onTap: () => _pickChannel(context),
      ),
      const SizedBox(height: 14),
      ..._identityFields(l10n),
      if (_error.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        Text(
          _error,
          style: AppText.listSubtitle.copyWith(color: AppColors.error),
        ),
      ],
      const SizedBox(height: 20),
      AppButton(
        label: l10n.grievanceSaveContinue,
        radius: 12,
        onPressed: _busy ? null : _continueIdentity,
      ),
    ];
  }

  List<Widget> _identityFields(AppLocalizations l10n) {
    return switch (_submitter) {
      'cooperative' || 'fpo' || 'ngo' => _organisationFields(l10n),
      'agent' => _agentFields(l10n),
      'woreda' => _woredaFields(l10n),
      _ => _farmerFields(l10n),
    };
  }

  List<Widget> _farmerFields(AppLocalizations l10n) {
    return <Widget>[
      _textField(
        label: l10n.fullName,
        controller: _name,
        hint: l10n.grievanceNameHint,
      ),
      const SizedBox(height: 14),
      _faydaField(l10n, l10n.faydaId),
      const SizedBox(height: 14),
      _contactFields(
        l10n,
        mobileLabel: l10n.grievanceFieldContactNumber,
        emailLabel: l10n.grievanceFieldContactEmail,
      ),
    ];
  }

  List<Widget> _agentFields(AppLocalizations l10n) {
    return <Widget>[
      _textField(
        label: l10n.grievanceFieldFarmerName,
        controller: _name,
        hint: l10n.grievanceNameHint,
      ),
      const SizedBox(height: 14),
      _faydaField(l10n, l10n.faydaId),
      const SizedBox(height: 14),
      _contactFields(
        l10n,
        mobileLabel: l10n.grievanceFieldFarmerMobile,
        emailLabel: l10n.grievanceFieldFarmerEmail,
      ),
    ];
  }

  List<Widget> _organisationFields(AppLocalizations l10n) {
    final bool members = _submitter == 'cooperative' || _submitter == 'fpo';
    return <Widget>[
      _textField(
        label: l10n.grievanceFieldOrganisation,
        controller: _organisation,
        hint: l10n.grievanceOrganisationHint,
      ),
      const SizedBox(height: 14),
      _textField(
        label: l10n.grievanceFieldRegistration,
        controller: _registration,
        hint: _registrationHint(l10n),
      ),
      const SizedBox(height: 14),
      _textField(
        label: l10n.grievanceFieldRepresentative,
        controller: _representative,
        hint: l10n.grievanceNameHint,
      ),
      if (members) ...<Widget>[
        const SizedBox(height: 14),
        _textField(
          label: l10n.grievanceFieldMembers,
          controller: _members,
          hint: l10n.grievanceMembersHint,
          keyboardType: TextInputType.number,
        ),
      ],
      const SizedBox(height: 14),
      _faydaField(l10n, l10n.grievanceFieldRepresentativeFayda),
      const SizedBox(height: 14),
      _contactFields(
        l10n,
        mobileLabel: l10n.grievanceFieldContactMobile,
        emailLabel: l10n.grievanceFieldContactEmail,
      ),
    ];
  }

  List<Widget> _woredaFields(AppLocalizations l10n) {
    return <Widget>[
      _textField(
        label: l10n.grievanceFieldOfficeName,
        controller: _office,
        hint: l10n.grievanceOfficeHint,
      ),
      const SizedBox(height: 14),
      _textField(
        label: l10n.grievanceFieldAdminZone,
        controller: _adminZone,
        hint: l10n.grievanceAdminZoneHint,
      ),
      const SizedBox(height: 14),
      _textField(
        label: l10n.grievanceFieldOfficial,
        controller: _official,
        hint: l10n.grievanceNameHint,
      ),
      const SizedBox(height: 14),
      _faydaField(l10n, l10n.grievanceFieldOfficialFayda),
      const SizedBox(height: 14),
      _contactFields(
        l10n,
        mobileLabel: l10n.grievanceFieldContactMobile,
        emailLabel: l10n.grievanceFieldContactEmail,
      ),
    ];
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return AppTextField(
      fillColor: AppTone.card,
      radius: 12,
      label: label,
      controller: controller,
      hint: hint,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
    );
  }

  Widget _faydaField(AppLocalizations l10n, String label) {
    final String fayda = _fayda.text.trim();
    return AppTextField(
      fillColor: AppTone.card,
      radius: 12,
      label: label,
      controller: _fayda,
      hint: l10n.grievanceFaydaHint,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      obscureText: fayda.isNotEmpty && !_showFayda,
      suffixIcon: _showFayda
          ? Icons.visibility_outlined
          : Icons.visibility_off_outlined,
      onSuffix: () => setState(() => _showFayda = !_showFayda),
    );
  }

  Widget _contactFields(
    AppLocalizations l10n, {
    required String mobileLabel,
    required String emailLabel,
  }) {
    return Column(
      children: <Widget>[
        AppTextField(
          fillColor: AppTone.card,
          radius: 12,
          label: mobileLabel,
          controller: _phoneField,
          hint: l10n.grievancePhoneHint,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 14),
        AppTextField(
          fillColor: AppTone.card,
          radius: 12,
          label: emailLabel,
          controller: _emailField,
          hint: l10n.grievanceEmailHint,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }

  String _registrationHint(AppLocalizations l10n) {
    return switch (_submitter) {
      'fpo' => l10n.grievanceFpoRegistrationHint,
      'ngo' => l10n.grievanceNgoRegistrationHint,
      _ => l10n.grievanceRegistrationHint,
    };
  }

  List<Widget> _details(AppLocalizations l10n) {
    return <Widget>[
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldCategory,
        hint: '',
        value: _categoryLabel(l10n),
        onTap: () => _pickCategory(context),
      ),
      const SizedBox(height: 14),
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceDetailsType,
        hint: '',
        value: _typeLabel(l10n),
        onTap: () => _pickType(context),
      ),
      const SizedBox(height: 14),
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldRegion,
        hint: '',
        icon: Icons.location_on_outlined,
        iconColor: AppColors.greenText,
        value: _regionName(l10n),
        onTap: () => _pickRegion(context),
      ),
      const SizedBox(height: 14),
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldZone,
        hint: l10n.grievanceZoneHint,
        value: _zoneLabel(l10n),
        onTap: _pickZone,
      ),
      const SizedBox(height: 14),
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldWoreda,
        hint: l10n.grievanceWoredaHint,
        value: _woredaLabel(l10n),
        onTap: _pickWoreda,
      ),
      const SizedBox(height: 14),
      PickerField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldKebele,
        hint: l10n.grievanceKebeleHint,
        value: _kebeleLabel(l10n),
        onTap: _pickKebele,
      ),
      const SizedBox(height: 14),
      AppTextField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldProvider,
        controller: _provider,
        focusNode: _providerFocus,
        hint: l10n.grievanceProviderHint,
        textInputAction: TextInputAction.next,
        onTap: _openProviders,
      ),
      if (_providerOpen &&
          _providersLoaded &&
          _providerMatches.isEmpty) ...<Widget>[
        const SizedBox(height: 8),
        Text(
          l10n.grievanceProviderEmpty,
          style: AppText.listSubtitle.copyWith(color: AppColors.hint),
        ),
      ],
      for (final ServiceProvider provider in _providerChoices) ...<Widget>[
        const SizedBox(height: 8),
        OptionRow(
          title: provider.name,
          subtitle: provider.subtitle.isEmpty ? null : provider.subtitle,
          selected: provider.name == _provider.text.trim(),
          radius: 12,
          checkColor: AppColors.greenText,
          onTap: () => _chooseProvider(provider),
        ),
      ],
      const SizedBox(height: 14),
      AppTextField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldDescription,
        controller: _description,
        hint: l10n.grievanceDescriptionHint,
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: 14),
      GrievanceVoiceNote(
        key: const Key('grievance-voice-note'),
        clip: _voiceBytes,
        seconds: _voiceSeconds,
        fileName: _voiceName,
        onChanged: _setVoice,
      ),
      const SizedBox(height: 14),
      AppTextField(
        fillColor: AppTone.card,
        radius: 12,
        label: l10n.grievanceFieldOutcome,
        controller: _outcome,
        hint: l10n.grievanceOutcomeHint,
        textInputAction: TextInputAction.done,
      ),
      const SizedBox(height: 16),
      Text(l10n.grievanceFieldEvidence.toUpperCase(), style: AppText.meta),
      const SizedBox(height: 8),
      AddPhotoWell(
        label: l10n.attachEvidence,
        background: AppTone.card,
        radius: 12,
        dashed: true,
        onTap: _pickEvidence,
      ),
      const SizedBox(height: 8),
      Text(
        _evidenceName.isEmpty ? l10n.grievanceEvidenceHint : _evidenceName,
        style: AppText.listSubtitle.copyWith(color: AppColors.hint),
      ),
      if (_error.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        Text(
          _error,
          style: AppText.listSubtitle.copyWith(color: AppColors.error),
        ),
      ],
      const SizedBox(height: 20),
      AppButton(
        label: l10n.grievanceSaveContinue,
        radius: 12,
        onPressed: _continueDetails,
      ),
    ];
  }

  void _continueDetails() {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!_detailsReady()) {
      setState(() => _error = l10n.grievanceDescriptionRequired);
      return;
    }
    setState(() {
      _error = '';
      _step = 2;
    });
  }

  bool _detailsReady() {
    return _description.text.trim().isNotEmpty || _hasVoice;
  }

  Future<void> _goToStep(int target) async {
    if (_busy || target == _step) {
      return;
    }
    if (target < _step) {
      setState(() {
        _error = '';
        _step = target;
      });
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!_identityReady()) {
      setState(() {
        _step = 0;
        _error = l10n.grievanceFieldRequired;
      });
      return;
    }
    if (_step == 0) {
      await _continueIdentity();
      if (!mounted || !_identityReady()) {
        return;
      }
    }
    if (target == 1) {
      return;
    }
    if (!_detailsReady()) {
      setState(() {
        _step = 1;
        _error = l10n.grievanceDescriptionRequired;
      });
      return;
    }
    setState(() {
      _error = '';
      _step = 2;
    });
  }

  List<Widget> _review(AppLocalizations l10n) {
    final String description = _description.text.trim();
    final String provider = _provider.text.trim();
    final String outcome = _outcome.text.trim();
    final String place = <String>[
      _regionName(l10n),
      if (_zoneLabel(l10n) case final String zone) zone,
      if (_woredaLabel(l10n) case final String woreda) woreda,
      if (_kebeleLabel(l10n) case final String kebele) kebele,
    ].join(', ');
    return <Widget>[
      Text(l10n.grievanceTicketNotice, style: AppText.section),
      const SizedBox(height: 12),
      DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: AppColors.cardShadows,
          color: AppTone.card,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: <Widget>[
              _ReviewRow(
                label: l10n.grievanceFieldSubmitterType,
                value: grievanceSubmitterName(l10n, _submitter),
              ),
              _ReviewRow(
                label: l10n.grievanceReviewChannel,
                value: grievanceChannelName(l10n, _channel),
              ),
              ..._reviewIdentity(l10n),
              _ReviewRow(
                label: l10n.grievanceReviewService,
                value: _categoryLabel(l10n),
              ),
              _ReviewRow(
                label: l10n.grievanceReviewType,
                value: _typeLabel(l10n),
              ),
              _ReviewRow(label: l10n.grievanceReviewLocation, value: place),
              _ReviewRow(
                label: l10n.grievanceFieldDescription,
                value: description.isEmpty && _hasVoice
                    ? l10n.grievanceVoiceAttached
                    : _shown(description, l10n),
              ),
              _ReviewRow(
                label: l10n.grievanceReviewProvider,
                value: _shown(provider, l10n),
              ),
              _ReviewRow(
                label: l10n.grievanceReviewOutcome,
                value: _shown(outcome, l10n),
              ),
              _ReviewRow(
                label: l10n.grievanceReviewAttachments,
                value: _attachmentReview(l10n),
              ),
            ],
          ),
        ),
      ),
      if (_hasVoice) ...<Widget>[
        const SizedBox(height: 12),
        GrievanceVoiceNote(
          key: const Key('grievance-voice-review'),
          listenOnly: true,
          clip: _voiceBytes,
          seconds: _voiceSeconds,
          fileName: _voiceName,
        ),
      ],
      const SizedBox(height: 16),
      _CheckRow(
        checked: _anonymous,
        label: l10n.grievanceAnonymous,
        onChanged: (bool value) => setState(() => _anonymous = value),
      ),
      _CheckRow(
        checked: _contact,
        label: l10n.grievanceContactMe,
        onChanged: (bool value) => setState(() => _contact = value),
      ),
      _CheckRow(
        checked: _consent,
        label: l10n.grievanceConsentShare,
        onChanged: (bool value) => setState(() => _consent = value),
      ),
      if (_error.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        Text(
          _error,
          style: AppText.listSubtitle.copyWith(color: AppColors.error),
        ),
      ],
      const SizedBox(height: 16),
      AppButton(
        label: l10n.submitGrievance,
        radius: 12,
        onPressed: () => _submit(l10n),
      ),
    ];
  }

  List<Widget> _reviewIdentity(AppLocalizations l10n) {
    final Widget faydaRow = _ReviewRow(
      label: _faydaLabel(l10n),
      value: _faydaReview(l10n),
      icon: _fayda.text.trim().isEmpty
          ? null
          : (_revealFayda
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined),
      onIcon: _fayda.text.trim().isEmpty
          ? null
          : () => setState(() => _revealFayda = !_revealFayda),
    );
    return switch (_submitter) {
      'cooperative' || 'fpo' || 'ngo' => <Widget>[
        _ReviewRow(
          label: l10n.grievanceFieldOrganisation,
          value: _shown(_organisation.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceFieldRegistration,
          value: _shown(_registration.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceFieldRepresentative,
          value: _shown(_representative.text, l10n),
        ),
        if (_submitter == 'cooperative' || _submitter == 'fpo')
          _ReviewRow(
            label: l10n.grievanceFieldMembers,
            value: _shown(_members.text, l10n),
          ),
        faydaRow,
        _ReviewRow(
          label: l10n.grievanceFieldContactMobile,
          value: _shown(_phoneField.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceReviewEmail,
          value: _shown(_emailField.text, l10n),
        ),
      ],
      'agent' => <Widget>[
        _ReviewRow(
          label: l10n.grievanceFieldFarmerName,
          value: _shown(_name.text, l10n),
        ),
        faydaRow,
        _ReviewRow(
          label: l10n.grievanceFieldFarmerMobile,
          value: _shown(_phoneField.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceFieldFarmerEmail,
          value: _shown(_emailField.text, l10n),
        ),
      ],
      'woreda' => <Widget>[
        _ReviewRow(
          label: l10n.grievanceFieldOfficeName,
          value: _shown(_office.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceFieldAdminZone,
          value: _shown(_adminZone.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceFieldOfficial,
          value: _shown(_official.text, l10n),
        ),
        faydaRow,
        _ReviewRow(
          label: l10n.grievanceFieldContactMobile,
          value: _shown(_phoneField.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceReviewEmail,
          value: _shown(_emailField.text, l10n),
        ),
      ],
      _ => <Widget>[
        _ReviewRow(label: l10n.fullName, value: _shown(_name.text, l10n)),
        faydaRow,
        _ReviewRow(
          label: l10n.grievanceFieldContactNumber,
          value: _shown(_phoneField.text, l10n),
        ),
        _ReviewRow(
          label: l10n.grievanceReviewEmail,
          value: _shown(_emailField.text, l10n),
        ),
      ],
    };
  }

  String _faydaLabel(AppLocalizations l10n) {
    return switch (_submitter) {
      'cooperative' || 'fpo' || 'ngo' => l10n.grievanceFieldRepresentativeFayda,
      'woreda' => l10n.grievanceFieldOfficialFayda,
      _ => l10n.faydaId,
    };
  }

  String _attachmentReview(AppLocalizations l10n) {
    if (_evidenceName.isEmpty && !_hasVoice) {
      return l10n.grievanceNoFile;
    }
    if (_evidenceName.isEmpty) {
      return _voiceName.isEmpty ? l10n.grievanceVoiceAttached : _voiceName;
    }
    if (!_hasVoice) {
      return _evidenceName;
    }
    return '$_evidenceName, ${_voiceName.isEmpty ? l10n.grievanceVoiceAttached : _voiceName}';
  }

  void _setVoice(Uint8List? bytes, int seconds) {
    setState(() {
      if (bytes == null || bytes.isEmpty) {
        _voiceBytes = null;
        _voiceSeconds = 0;
        _voiceName = '';
        _voiceRecordedAt = null;
        return;
      }
      _voiceRecordedAt ??= DateTime.now();
      _voiceBytes = bytes;
      _voiceSeconds = seconds;
      _voiceName = grievanceVoiceFileName(bytes, recordedAt: _voiceRecordedAt);
      _error = '';
    });
  }

  String _shown(String value, AppLocalizations l10n) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      return l10n.notProvided;
    }
    return trimmed;
  }

  String _faydaReview(AppLocalizations l10n) {
    final String fayda = _fayda.text.trim();
    if (fayda.isEmpty) {
      return l10n.notProvided;
    }
    if (_revealFayda) {
      return fayda;
    }
    return List<String>.filled(fayda.length, '•').join();
  }

  Future<void> _pickEvidence() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['jpg', 'jpeg', 'png', 'pdf', 'mp3'],
      );
      if (!mounted || file == null || file.name.trim().isEmpty) {
        return;
      }
      final Uint8List bytes = await file.readAsBytes();
      if (!mounted || bytes.isEmpty) {
        return;
      }
      setState(() {
        _evidenceName = file.name.trim();
        _evidenceBytes = bytes;
      });
    } on Object {
      // The picker is unavailable when no files can be chosen.
    }
  }

  Future<void> _pickSubmitter(BuildContext context) async {
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GrievanceSubmitterPage(selectedId: _submitter),
      ),
    );
    if (!mounted || id == null) {
      return;
    }
    setState(() {
      _submitter = id;
      _error = '';
    });
  }

  Future<void> _pickChannel(BuildContext context) async {
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GrievanceChannelPage(selectedId: _channel),
      ),
    );
    if (!mounted || id == null) {
      return;
    }
    setState(() => _channel = id);
  }

  Future<void> _pickCategory(BuildContext context) async {
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GrievanceCategoryPage(
          selectedId: _category,
          choices: _options?.categories ?? const <GrievanceChoice>[],
        ),
      ),
    );
    if (!mounted || id == null || id == _category) {
      return;
    }
    final List<String> types = _typeIds(id);
    setState(() {
      _category = id;
      if (types.isNotEmpty && !types.contains(_type)) {
        _type = types.first;
      }
    });
  }

  Future<void> _pickType(BuildContext context) async {
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GrievanceTypePage(
          categoryId: _category,
          selectedId: _type,
          categoryName: _categoryLabel(AppLocalizations.of(context)),
          choices: _options?.typesFor(_category) ?? const <GrievanceChoice>[],
        ),
      ),
    );
    if (!mounted || id == null) {
      return;
    }
    setState(() => _type = id);
  }

  String _regionName(AppLocalizations l10n) {
    for (final AdminArea area in _regions) {
      if (area.id == _region) {
        return area.name;
      }
    }
    return grievanceRegionName(l10n, _region);
  }

  Future<void> _continueIdentity() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!_identityReady()) {
      setState(() => _error = l10n.grievanceFieldRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
      _step = 1;
    });
    final List<AdminArea> areas = await _loadRegions();
    final GrievanceOptions? options = _options ?? await _loadOptions();
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      if (areas.isNotEmpty) {
        _regions = areas;
        final String current = _regionName(AppLocalizations.of(context));
        bool matched = false;
        for (final AdminArea area in areas) {
          if (area.id == _region || area.name == current) {
            if (area.id != _region) {
              _clearPlaces();
            }
            _region = area.id;
            matched = true;
            break;
          }
        }
        if (!matched) {
          _region = areas.first.id;
          _clearPlaces();
        }
      }
      if (options != null) {
        _options = options;
        _applyOptions(options);
      }
    });
  }

  void _applyOptions(GrievanceOptions options) {
    for (final GrievanceChoice choice in options.categories) {
      if (choice.name == _category) {
        _category = choice.id;
        break;
      }
    }
    if (!options.categories.any(
      (GrievanceChoice choice) => choice.id == _category,
    )) {
      _category = options.categories.first.id;
    }
    final List<GrievanceChoice> types = options.typesFor(_category);
    if (types.isNotEmpty &&
        !types.any((GrievanceChoice type) => type.id == _type)) {
      _type = types.first.id;
    }
  }

  bool _identityReady() {
    bool filled(TextEditingController controller) =>
        controller.text.trim().isNotEmpty;
    final bool contact = filled(_phoneField) && filled(_emailField);
    return switch (_submitter) {
      'cooperative' || 'fpo' =>
        filled(_organisation) &&
            filled(_registration) &&
            filled(_representative) &&
            filled(_members) &&
            filled(_fayda) &&
            contact,
      'ngo' =>
        filled(_organisation) &&
            filled(_registration) &&
            filled(_representative) &&
            filled(_fayda) &&
            contact,
      'woreda' =>
        filled(_office) &&
            filled(_adminZone) &&
            filled(_official) &&
            filled(_fayda) &&
            contact,
      _ => filled(_name) && filled(_fayda) && contact,
    };
  }

  void _clearPlaces() {
    _zone = '';
    _woreda = '';
    _kebele = '';
    _zones = const <AdminArea>[];
    _woredas = const <AdminArea>[];
    _kebeles = const <AdminArea>[];
  }

  Future<List<AdminArea>> _loadRegions() async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return const <AdminArea>[];
    }
    final GrievanceApi api = GrievanceApi(ref.read(apiClientProvider));
    try {
      await ref.read(accountStoreProvider).keepSession(await api.refresh());
    } on Object {
      // The region request still runs with the current session.
    }
    try {
      final result = await api.regions();
      if (!result.ok) {
        return const <AdminArea>[];
      }
      return areasFromResponse(result.json);
    } on Object {
      return const <AdminArea>[];
    }
  }

  Future<void> _pickRegion(BuildContext context) async {
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) =>
            GrievanceRegionPage(selectedId: _region, areas: _regions),
      ),
    );
    if (!mounted || id == null || id == _region) {
      return;
    }
    if (_remote) {
      setState(() {
        _region = id;
        _clearPlaces();
        _busy = true;
      });
      final List<AdminArea> zones = await _loadChild('Zone', id);
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _zones = zones;
      });
      return;
    }
    final List<String>? woredas = grievanceWoredas[id];
    final List<String>? zones = grievanceZones[id];
    setState(() {
      _region = id;
      if (woredas != null && !woredas.contains(_woreda)) {
        _woreda = woredas.first;
      }
      if (zones != null && !zones.contains(_zone)) {
        _zone = '';
      }
    });
  }

  Future<void> _pickZone() async {
    if (_remote) {
      setState(() => _busy = true);
      final List<AdminArea> zones = await _loadChild('Zone', _region);
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _zones = zones;
      });
    }
    if (!mounted) {
      return;
    }
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GrievanceZonePage(
          regionId: _region,
          selectedId: _zone,
          areas: _zones,
          remote: _remote,
        ),
      ),
    );
    if (!mounted || id == null || id == _zone) {
      return;
    }
    setState(() {
      _zone = id;
      if (_remote) {
        _woreda = '';
        _kebele = '';
        _woredas = const <AdminArea>[];
        _kebeles = const <AdminArea>[];
        _busy = true;
      }
    });
    if (!_remote) {
      return;
    }
    final List<AdminArea> woredas = await _loadChild('Woreda', id);
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _woredas = woredas;
    });
  }

  Future<void> _pickWoreda() async {
    if (_remote && _zone.isNotEmpty) {
      setState(() => _busy = true);
      final List<AdminArea> woredas = await _loadChild('Woreda', _zone);
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _woredas = woredas;
      });
    }
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GrievanceWoredaPage(
          regionId: _region,
          selectedId: _woreda,
          regionName: _remote
              ? (_zoneLabel(l10n) ?? _regionName(l10n))
              : _regionName(l10n),
          areas: _woredas,
          remote: _remote,
        ),
      ),
    );
    if (!mounted || id == null || id == _woreda) {
      return;
    }
    setState(() {
      _woreda = id;
      if (_remote) {
        _kebele = '';
        _kebeles = const <AdminArea>[];
        _busy = true;
      }
    });
    if (!_remote) {
      return;
    }
    final List<AdminArea> kebeles = await _loadChild('Kebele', id);
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _kebeles = kebeles;
    });
  }

  Future<void> _pickKebele() async {
    if (_remote && _woreda.isNotEmpty) {
      setState(() => _busy = true);
      final List<AdminArea> kebeles = await _loadChild('Kebele', _woreda);
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _kebeles = kebeles;
      });
    }
    if (!mounted) {
      return;
    }
    final String? id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GrievanceKebelePage(
          selectedId: _kebele,
          areas: _kebeles,
          remote: _remote,
        ),
      ),
    );
    if (!mounted || id == null) {
      return;
    }
    setState(() => _kebele = id);
  }

  Future<List<AdminArea>> _loadChild(String level, String parent) async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return const <AdminArea>[];
    }
    try {
      final ApiResult result = await GrievanceApi(ref.read(apiClientProvider))
          .areas(level: level, parent: parent);
      if (!result.ok) {
        return const <AdminArea>[];
      }
      return areasFromResponse(result.json);
    } on Object {
      return const <AdminArea>[];
    }
  }

  Future<List<ServiceProvider>?> _loadProviders() async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return null;
    }
    try {
      final GrievanceApi api = GrievanceApi(ref.read(apiClientProvider));
      final List<ServiceProvider> providers = <ServiceProvider>[];
      for (int page = 1; page <= 20; page++) {
        final ApiResult result = await api.providers(page: page);
        if (!result.ok) {
          return page == 1 ? null : providers;
        }
        providers.addAll(serviceProvidersFromResponse(result.json));
        if (!serviceProvidersHaveNext(result.json)) {
          return providers;
        }
      }
      return providers;
    } on Object {
      return null;
    }
  }

  List<ServiceProvider> get _providerMatches {
    final String query = _provider.text.trim().toLowerCase();
    if (query.isEmpty) {
      return _providers;
    }
    return <ServiceProvider>[
      for (final ServiceProvider provider in _providers)
        if (provider.name.toLowerCase().contains(query) ||
            provider.type.toLowerCase().contains(query) ||
            provider.area.toLowerCase().contains(query))
          provider,
    ];
  }

  List<ServiceProvider> get _providerChoices {
    if (!_providerOpen || !_providersLoaded) {
      return const <ServiceProvider>[];
    }
    return _providerMatches;
  }

  String? _providerId() {
    final String query = _provider.text.trim().toLowerCase();
    if (query.isEmpty) {
      return null;
    }
    for (final ServiceProvider provider in _providers) {
      if (provider.name.toLowerCase() == query && provider.id.isNotEmpty) {
        return provider.id;
      }
    }
    return null;
  }

  String? _areaName(List<AdminArea> areas, String id) {
    for (final AdminArea area in areas) {
      if (area.id == id) {
        return area.name;
      }
    }
    return null;
  }

  String? _zoneLabel(AppLocalizations l10n) {
    if (_zone.isEmpty) {
      return null;
    }
    return _areaName(_zones, _zone) ?? grievanceZoneName(l10n, _zone);
  }

  String? _woredaLabel(AppLocalizations l10n) {
    if (_woreda.isEmpty) {
      return null;
    }
    return _areaName(_woredas, _woreda) ?? grievanceWoredaName(l10n, _woreda);
  }

  String? _kebeleLabel(AppLocalizations l10n) {
    if (_kebele.isEmpty) {
      return null;
    }
    return _areaName(_kebeles, _kebele) ?? grievanceKebeleName(l10n, _kebele);
  }

  String _administrativeArea() {
    for (final String id in <String>[_kebele, _woreda, _zone, _region]) {
      if (id.trim().isNotEmpty) {
        return id.trim();
      }
    }
    return '';
  }

  String _submitterName() {
    return switch (_submitter) {
      'cooperative' || 'fpo' || 'ngo' => _representative.text.trim(),
      'woreda' => _official.text.trim(),
      _ => _name.text.trim(),
    };
  }

  ({String code, String number}) _phoneParts() {
    String digits = _phoneField.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('251') && digits.length > 9) {
      digits = digits.substring(3);
    }
    return (code: '+251', number: digits);
  }

  Future<void> _submit(AppLocalizations l10n) async {
    final String typed = _description.text.trim();
    final String details = typed.isEmpty && _hasVoice
        ? l10n.grievanceVoiceFallback
        : typed;
    final bool online = await ref.read(connectivityPortProvider).isOnline;
    if (!mounted) {
      return;
    }
    if (online) {
      setState(() {
        _busy = true;
        _error = '';
      });
      final SubmittedTicket? ticket = await _post(details);
      if (!mounted) {
        return;
      }
      if (ticket == null) {
        setState(() {
          _busy = false;
          _error = _error.isEmpty ? l10n.grievanceSubmitFailed : _error;
        });
        return;
      }
      _remember(
        l10n,
        details: details,
        reference: ticket.ticket,
        id: ticket.ticket,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      return;
    }
    final int serial = 12346 + ref.read(grievanceListProvider).length;
    _remember(
      l10n,
      details: details,
      id: 'new-$serial',
      reference: grievanceReference(
        regionId: _region,
        woredaId: _woreda,
        categoryId: _category,
        serial: serial,
      ),
    );
    Navigator.of(context).pop();
  }

  String _categoryLabel(AppLocalizations l10n) {
    for (final GrievanceChoice choice
        in _options?.categories ?? const <GrievanceChoice>[]) {
      if (choice.id == _category) {
        return choice.name;
      }
    }
    return grievanceCategoryName(l10n, _category);
  }

  String _typeLabel(AppLocalizations l10n) {
    for (final GrievanceChoice choice
        in _options?.types ?? const <GrievanceChoice>[]) {
      if (choice.id == _type) {
        return choice.name;
      }
    }
    return grievanceTypeName(l10n, _type);
  }

  List<String> _typeIds(String categoryId) {
    final List<GrievanceChoice> remote =
        _options?.typesFor(categoryId) ?? const <GrievanceChoice>[];
    if (remote.isNotEmpty) {
      return <String>[for (final GrievanceChoice choice in remote) choice.id];
    }
    final List<GrievanceTypeChoice> local = grievanceTypesForCategory(
      grievanceCategoryName(AppLocalizations.of(context), categoryId),
    );
    if (local.isNotEmpty) {
      return <String>[for (final GrievanceTypeChoice type in local) type.id];
    }
    return grievanceTypes[categoryId] ?? grievanceTypes['credit']!;
  }

  String _submissionChannel() {
    final GrievanceOptions? options = _options;
    if (_channel == 'web') {
      return options?.webChannel ?? 'Web Portal';
    }
    if (_channel == 'mobile') {
      return options?.mobileChannel ?? 'Mobile App';
    }
    return grievanceChannelName(AppLocalizations.of(context), _channel);
  }

  Future<GrievanceOptions?> _loadOptions() async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return null;
    }
    try {
      final ApiResult result = await GrievanceApi(ref.read(apiClientProvider))
          .options();
      if (!result.ok) {
        return null;
      }
      return optionsFromResponse(result.json);
    } on Object {
      return null;
    }
  }

  Future<SubmittedTicket?> _post(String details) async {
    final GrievanceApi api = GrievanceApi(ref.read(apiClientProvider));
    try {
      await ref.read(accountStoreProvider).keepSession(await api.refresh());
    } on Object {
      // The submit request still runs with the current session.
    }
    if (!mounted) {
      return null;
    }
    try {
      final AppLocalizations l10n = AppLocalizations.of(context);
      final ({String code, String number}) phone = _phoneParts();
      final ApiResult result = await api.submit(
        grievanceSubmitBody(
          clientSubmissionUuid: _clientUuid,
          submissionChannel: _submissionChannel(),
          submitterType: grievanceSubmitterName(l10n, _submitter),
          submitterName: _submitterName(),
          countryCode: phone.code,
          phoneNumber: phone.number,
          contactEmail: _emailField.text.trim(),
          administrativeArea: _administrativeArea(),
          administrativeUnit: _kebeleLabel(l10n) ?? '',
          serviceCategory: _categoryLabel(l10n),
          grievanceType: _type,
          description: details,
          desiredOutcome: _outcome.text.trim(),
          consent: _consent,
          anonymous: _anonymous,
          serviceProviderId: _providerId(),
        ),
        files: _attachments(),
      );
      final SubmittedTicket? ticket = submittedFromResponse(result.json);
      if (!result.ok || ticket == null) {
        _error = result.message ?? '';
        return null;
      }
      return ticket;
    } on Object {
      return null;
    }
  }

  List<({String name, List<int> bytes})> _attachments() {
    return <({String name, List<int> bytes})>[
      if (_evidenceBytes != null &&
          _evidenceBytes!.isNotEmpty &&
          _evidenceName.isNotEmpty)
        (name: _evidenceName, bytes: _evidenceBytes!),
      if (_hasVoice)
        (
          name: _voiceName.isEmpty
              ? grievanceVoiceFileName(_voiceBytes!)
              : _voiceName,
          bytes: _voiceBytes!,
        ),
    ];
  }

  void _remember(
    AppLocalizations l10n, {
    required String details,
    required String id,
    required String reference,
  }) {
    ref
        .read(grievanceListProvider.notifier)
        .add(
          GrievanceRecord(
            id: id,
            reference: reference,
            categoryId: _options == null ? _category : _categoryLabel(l10n),
            typeId: _options == null ? _type : _typeLabel(l10n),
            regionId: _remote ? _regionName(l10n) : _region,
            woredaId: _remote ? (_woredaLabel(l10n) ?? '') : _woreda,
            kebele: _kebeleLabel(l10n) ?? '',
            statusId: 'submitted',
            filed: '14 Oct 2026',
            updated: '14 Oct 2026',
            title: details.isEmpty
                ? (_hasVoice ? l10n.grievanceVoiceAttached : _typeLabel(l10n))
                : details,
            description: details.isEmpty
                ? (_hasVoice
                      ? l10n.grievanceVoiceFallback
                      : l10n.grievanceHelpBody)
                : details,
            place: <String>[
              if (_kebeleLabel(l10n) case final String kebele) kebele,
              if (_woredaLabel(l10n) case final String woreda) woreda,
              if (_zoneLabel(l10n) case final String zone) zone,
              _regionName(l10n),
            ].join(', '),
          ),
        );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({
    required this.step,
    required this.l10n,
    required this.onSelect,
  });

  final int step;
  final AppLocalizations l10n;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final List<String> labels = <String>[
      l10n.grievanceStepIdentity,
      l10n.grievanceStepDetails,
      l10n.grievanceStepReview,
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int index = 0; index < labels.length; index++) ...<Widget>[
          Expanded(
            child: Semantics(
              button: true,
              selected: index == step,
              label: labels[index],
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(index),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: _line(index > 0, index <= step)),
                        _dot(index + 1, index == step, index < step),
                        Expanded(
                          child: _line(index < labels.length - 1, index < step),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      labels[index],
                      textAlign: TextAlign.center,
                      style: AppText.listSubtitle.copyWith(
                        fontSize: 12,
                        height: 1.3,
                        color: index == step
                            ? AppColors.textPrimary
                            : AppColors.hint,
                        fontWeight: index == step
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _line(bool visible, bool filled) {
    return Container(
      height: 2,
      color: visible
          ? (filled ? AppColors.buttonFill : AppColors.buttonBorder)
          : const Color(0x00000000),
    );
  }

  Widget _dot(int number, bool current, bool done) {
    final bool active = current || done;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? AppColors.buttonFill : AppColors.surface,
        shape: BoxShape.circle,
        border: active ? null : Border.all(color: AppColors.buttonBorder),
      ),
      child: SizedBox.square(
        dimension: 28,
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              color: active ? AppColors.onFilled : AppColors.hint,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.label,
    required this.value,
    this.icon,
    this.onIcon,
  });

  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onIcon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: Text(label.toUpperCase(), style: AppText.meta)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppText.listTitle.copyWith(fontSize: 14),
            ),
          ),
          if (icon != null) ...<Widget>[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onIcon,
              behavior: HitTestBehavior.opaque,
              child: Icon(icon, size: 18, color: AppColors.body),
            ),
          ],
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.checked,
    required this.label,
    required this.onChanged,
  });

  final bool checked;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!checked),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              checked ? Icons.check_box : Icons.check_box_outline_blank,
              color: AppColors.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppText.listSubtitle.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _newClientUuid() {
  final Random random = Random.secure();
  final List<int> bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int value) => value.toRadixString(16).padLeft(2, '0');
  final String raw = bytes.map(hex).join();
  return '${raw.substring(0, 8)}-${raw.substring(8, 12)}-'
      '${raw.substring(12, 16)}-${raw.substring(16, 20)}-${raw.substring(20)}';
}
