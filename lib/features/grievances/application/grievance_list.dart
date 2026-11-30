import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_result.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/local_account.dart';
import '../data/grievance_api.dart';
import '../data/grievance_catalog.dart';

class GrievanceList extends Notifier<List<GrievanceRecord>> {
  @override
  List<GrievanceRecord> build() {
    ref.keepAlive();
    return seedGrievances();
  }

  /// Replaces the saved samples when the grievance service answers.
  Future<void> reload() async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return;
    }
    final GrievanceApi api = GrievanceApi(ref.read(apiClientProvider));
    try {
      await ref.read(accountStoreProvider).keepSession(await api.refresh());
    } on Object {
      // The list request still runs with the current session.
    }
    try {
      final List<GrievanceRecord>? items = await api.loadAll();
      if (items != null) {
        state = items;
      }
    } on Object {
      // Keep the list already on screen.
    }
  }

  /// Replaces one ticket with the timeline response. A miss leaves the list as it is.
  Future<void> refreshTicket(String id) async {
    if (!await ref.read(connectivityPortProvider).isOnline) {
      return;
    }
    GrievanceRecord? current;
    for (final GrievanceRecord item in state) {
      if (item.id == id) {
        current = item;
        break;
      }
    }
    if (current == null || current.reference.trim().isEmpty) {
      return;
    }
    try {
      final ApiResult result = await GrievanceApi(ref.read(apiClientProvider))
          .timeline(current.reference);
      final GrievanceRecord? remote = grievanceFromTimeline(result.json);
      if (!result.ok || remote == null) {
        return;
      }
      state = <GrievanceRecord>[
        for (final GrievanceRecord item in state)
          if (item.id == id)
            GrievanceRecord(
              id: item.id,
              reference: remote.reference,
              categoryId: remote.categoryId,
              typeId: remote.typeId,
              regionId: remote.regionId,
              woredaId: remote.woredaId,
              kebele: remote.kebele,
              statusId: remote.statusId,
              filed: remote.filed,
              updated: remote.updated,
              title: remote.title,
              description: remote.description,
              place: remote.place,
              notes: remote.notes,
            )
          else
            item,
      ];
    } on Object {
      // Keep the ticket already on screen.
    }
  }

  void add(GrievanceRecord item) {
    state = <GrievanceRecord>[item, ...state];
  }

  void addNote(String id, GrievanceNote note) {
    state = <GrievanceRecord>[
      for (final GrievanceRecord item in state)
        if (item.id == id)
          item.copyWith(notes: <GrievanceNote>[...item.notes, note])
        else
          item,
    ];
  }
}

final grievanceListProvider =
    NotifierProvider<GrievanceList, List<GrievanceRecord>>(GrievanceList.new);
