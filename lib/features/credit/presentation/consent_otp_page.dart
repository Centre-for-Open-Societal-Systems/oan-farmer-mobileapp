import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/network/api_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/busy_overlay.dart';
import '../../../core/widgets/light_app_bar.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/local_account.dart';
import '../data/consent_api.dart';

class ConsentOtpPage extends ConsumerStatefulWidget {
  const ConsentOtpPage({
    super.key,
    required this.consentRequest,
    required this.productId,
    this.maskedPhone = '',
    this.applicantName = '',
    this.applicantPhone = '',
    this.faydaId = '',
    this.farmerImage = '',
  });

  final String consentRequest;
  final String productId;
  final String maskedPhone;
  final String applicantName;
  final String applicantPhone;
  final String faydaId;
  final String farmerImage;

  @override
  ConsumerState<ConsentOtpPage> createState() => _ConsentOtpPageState();
}

class _ConsentOtpPageState extends ConsumerState<ConsentOtpPage> {
  late final TextEditingController _otp;
  late final FocusNode _otpFocus;
  bool _busy = false;
  int _otpSeconds = 60;
  Timer? _otpTimer;
  String? _otpError;

  @override
  void initState() {
    super.initState();
    _otp = TextEditingController();
    _otpFocus = FocusNode();
    _otp.addListener(_onOtpEdited);
    _startOtpCountdown();
  }

  @override
  void dispose() {
    _otpTimer?.cancel();
    _otp.removeListener(_onOtpEdited);
    _otp.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _startOtpCountdown() {
    _otpTimer?.cancel();
    _otpSeconds = 60;
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_otpSeconds <= 1) {
          _otpSeconds = 0;
          timer.cancel();
        } else {
          _otpSeconds -= 1;
        }
      });
    });
  }

  void _onOtpEdited() {
    if (!mounted) {
      return;
    }
    setState(() => _otpError = null);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool canResend = !_busy && _otpSeconds == 0;
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: BusyOverlay(
        busy: _busy,
        child: Scaffold(
          backgroundColor: pageBackground(context),
          body: Column(
            children: <Widget>[
              LightAppBar(title: l10n.otpVerification),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: <Widget>[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.greenBackground,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(12),
                        ),
                        border: Border.all(color: AppColors.buttonBorder),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Icon(
                              Icons.verified_user_outlined,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    l10n.consentAuthorization,
                                    style: AppText.listTitle.copyWith(
                                      color: AppColors.greenText,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.consentAuthorizationBody,
                                    style: AppText.listSubtitle.copyWith(
                                      color: AppColors.greenText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: AppColors.cardShadows,
                        color: AppTone.card,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(12),
                        ),
                        border: Border.all(color: AppColors.buttonBorder),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
                        child: Column(
                          children: <Widget>[
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.greenBackground,
                                shape: BoxShape.circle,
                              ),
                              child: SizedBox.square(
                                dimension: 56,
                                child: Icon(
                                  Icons.check,
                                  color: AppColors.primary,
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.enterVerificationCode,
                              style: AppText.section,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.otpSentRegisteredPhone,
                              textAlign: TextAlign.center,
                              style: AppText.listSubtitle,
                            ),
                            const SizedBox(height: 20),
                            _OtpBoxes(controller: _otp, focusNode: _otpFocus),
                            if (_otpError != null) ...<Widget>[
                              const SizedBox(height: 8),
                              Text(
                                _otpError!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 12,
                                  height: 1.2,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            AppButton(
                              label: l10n.verifyOtpApproveConsent,
                              onPressed: _busy ? null : _verify,
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  '${l10n.otpDidNotReceive} ',
                                  style: AppText.listSubtitle,
                                ),
                                GestureDetector(
                                  onTap: canResend ? _resend : null,
                                  child: Text(
                                    _otpSeconds == 0
                                        ? l10n.resendOtp
                                        : l10n.resendOtpIn(
                                            _otpClock(_otpSeconds),
                                          ),
                                    style: AppText.listTitle.copyWith(
                                      color: canResend
                                          ? AppColors.greenText
                                          : AppColors.body,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _otpClock(int seconds) {
    final int minutes = seconds ~/ 60;
    final int rest = seconds % 60;
    return '$minutes:${rest.toString().padLeft(2, '0')}';
  }

  Future<void> _resend() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _otpError = null;
    });
    final ConsentApi api = ConsentApi(ref.read(apiClientProvider));
    await ref
        .read(accountStoreProvider)
        .keepSession(await api.refreshSession());
    final ApiResult result = await api.resendConsentOtp(widget.consentRequest);
    if (!mounted) {
      return;
    }
    if (!result.ok || otpChallengeFromConsent(result.json) == null) {
      setState(() {
        _busy = false;
        _otpError = result.message ?? l10n.consentRequestFailed;
      });
      return;
    }
    _otp.clear();
    setState(() => _busy = false);
    _startOtpCountdown();
  }

  Future<void> _verify() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String code = _otp.text.trim();
    if (code.length < 6) {
      setState(() => _otpError = l10n.otpRequired);
      return;
    }
    setState(() {
      _busy = true;
      _otpError = null;
    });
    final ConsentApi api = ConsentApi(ref.read(apiClientProvider));
    await ref
        .read(accountStoreProvider)
        .keepSession(await api.refreshSession());
    final ApiResult verified = await api.verifyConsentOtp(
      consentRequest: widget.consentRequest,
      otpCode: code,
    );
    if (!mounted) {
      return;
    }
    if (!verified.ok || !otpVerified(verified.json)) {
      setState(() {
        _busy = false;
        _otpError = verified.message ?? l10n.consentRequestFailed;
      });
      return;
    }
    final String? requestId = consentRequestIdFromResponse(verified.json);
    if (requestId == null) {
      setState(() {
        _busy = false;
        _otpError = verified.message ?? l10n.consentRequestFailed;
      });
      return;
    }
    final ApiResult detail = await api.consentRequest(requestId);
    if (!mounted) {
      return;
    }
    final ConsentApproval? approval =
        consentApprovalFromResponse(detail.json) ??
        consentApprovalFromResponse(verified.json);
    if (approval == null) {
      setState(() {
        _busy = false;
        _otpError = detail.message ?? l10n.consentRequestFailed;
      });
      return;
    }
    setState(() => _busy = false);
    Navigator.of(context).pop(approval);
  }
}

class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({required this.controller, required this.focusNode});

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final String digits = controller.text;
    return GestureDetector(
      onTap: focusNode.requestFocus,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Opacity(
            opacity: 0,
            child: TextField(
              key: const Key('otp-field'),
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              maxLength: 6,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (int index = 0; index < 6; index++) ...<Widget>[
                if (index > 0) const SizedBox(width: 8),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTone.card,
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                    border: Border.all(
                      color: digits.length == index
                          ? AppColors.primary
                          : AppColors.buttonBorder,
                    ),
                  ),
                  child: SizedBox(
                    width: 42,
                    height: 48,
                    child: Center(
                      child: Text(
                        index < digits.length ? digits[index] : '',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontFamilyFallback: AppTheme.fontFamilyFallback,
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
