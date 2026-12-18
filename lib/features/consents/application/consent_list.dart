import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/consent_list_api.dart';

/// Consents from the farmer service. Empty until that call returns rows.
class ConsentList extends Notifier<List<ListedConsent>> {
  @override
  List<ListedConsent> build() {
    ref.keepAlive();
    Future<void>(() => reload());
    return const <ListedConsent>[];
  }

  /// A miss leaves the consents already on screen.
  Future<void> reload() async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return;
    }
    try {
      final List<ListedConsent>? consents = await ConsentListApi(
        ref.read(apiClientProvider),
      ).loadAll();
      if (consents == null) {
        return;
      }
      state = consents;
    } on Object {
      // Keep the consents already on screen.
    }
  }
}

final consentListProvider = NotifierProvider<ConsentList, List<ListedConsent>>(
  ConsentList.new,
);
