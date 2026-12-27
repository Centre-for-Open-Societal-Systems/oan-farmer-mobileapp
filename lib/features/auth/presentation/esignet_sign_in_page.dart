import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/screen_app_bar.dart';
import '../../profile/application/farmer_profile.dart';
import '../application/auth_providers.dart';
import '../application/auth_repository.dart';
import '../application/farmer_session.dart';
import '../data/esignet_auth.dart';
import 'farmer_auth_page.dart';

/// Opens the hosted eSignet page and returns when that page redirects back.
class EsignetSignInPage extends ConsumerStatefulWidget {
  const EsignetSignInPage({super.key});

  @override
  ConsumerState<EsignetSignInPage> createState() => _EsignetSignInPageState();
}

class _EsignetSignInPageState extends ConsumerState<EsignetSignInPage> {
  WebViewController? _controller;
  EsignetLaunch? _launch;
  bool _finished = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    if (mounted && (_error != null || _controller != null)) {
      setState(() {
        _loading = true;
        _error = null;
        _controller = null;
        _finished = false;
      });
    }
    final EsignetStart start = await ref
        .read(authGatewayProvider)
        .startNationalId();
    if (!mounted) {
      return;
    }
    final EsignetLaunch? launch = start.launch;
    if (launch == null) {
      setState(() {
        _loading = false;
        _error = start.message ?? 'National ID sign-in could not start.';
      });
      return;
    }
    _launch = launch;
    final WebViewController controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            if (_takeRedirect(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: _takeRedirect,
        ),
      )
      ..loadRequest(launch.authorizeUrl);
    if (!mounted) {
      return;
    }
    setState(() {
      _controller = controller;
      _loading = false;
    });
  }

  bool _takeRedirect(String url) {
    if (_finished) {
      return true;
    }
    final EsignetLaunch? launch = _launch;
    final Uri? navigation = Uri.tryParse(url);
    if (launch == null || navigation == null) {
      return false;
    }
    final EsignetRedirect? redirect = esignetRedirect(
      navigation: navigation,
      authorize: launch.authorizeUrl,
      callback: launch.callback,
    );
    if (redirect == null) {
      return false;
    }
    _finished = true;
    if (!redirect.accepted) {
      setState(() {
        _error = redirect.error ?? 'National ID sign-in was not accepted.';
        _controller = null;
      });
      return true;
    }
    _exchange(redirect.code!, redirect.state!);
    return true;
  }

  Future<void> _exchange(String code, String state) async {
    setState(() => _loading = true);
    final AuthAttempt attempt = await ref
        .read(authGatewayProvider)
        .finishNationalId(
          code: code,
          state: state,
          providerKey: _launch!.providerKey,
        );
    if (!mounted) {
      return;
    }
    if (!attempt.entered) {
      setState(() {
        _loading = false;
        _controller = null;
        _error = authAttemptMessage(AppLocalizations.of(context), attempt);
      });
      return;
    }
    await ref.read(farmerSessionProvider.notifier).signIn(rememberEmail: false);
    final String name = attempt.account?.fullName ?? '';
    if (name.isNotEmpty) {
      final FarmerProfile current =
          ref.read(farmerProfileProvider).value ?? FarmerProfile.defaults;
      await ref
          .read(farmerProfileProvider.notifier)
          .save(current.copyWith(name: name));
    }
    if (!mounted) {
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final WebViewController? controller = _controller;
    final bool rooted = !Navigator.of(context).canPop();
    final Widget body = _error != null
        ? Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  _error!,
                  style: AppText.listSubtitle.copyWith(
                    color: const Color(0xFFC4564A),
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(label: l10n.retry, onPressed: _open),
              ],
            ),
          )
        : controller == null
        ? const Center(child: CircularProgressIndicator())
        : Stack(
            children: <Widget>[
              WebViewWidget(controller: controller),
              if (_loading)
                const ColoredBox(
                  color: Color(0x66F7F3EA),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          );
    return Scaffold(
      backgroundColor: pageBackground(context),
      body: Column(
        children: <Widget>[
          if (!rooted) ScreenAppBar(title: l10n.nationalIdSignIn),
          Expanded(child: rooted ? SafeArea(child: body) : body),
        ],
      ),
    );
  }
}
