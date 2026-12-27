import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import 'ethiopia_time.dart';

/// Live clock for Ethiopia, shown beside the home weather label.
class EthiopiaClock extends StatefulWidget {
  const EthiopiaClock({super.key, required this.label});

  final String label;

  @override
  State<EthiopiaClock> createState() => _EthiopiaClockState();
}

class _EthiopiaClockState extends State<EthiopiaClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    final DateTime now = DateTime.now();
    final int waitMs = 60000 - (now.second * 1000 + now.millisecond);
    _timer = Timer(Duration(milliseconds: waitMs), () {
      if (!mounted) {
        return;
      }
      setState(() {});
      _timer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) {
          setState(() {});
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(
          widget.label,
          style: AppText.meta.copyWith(fontSize: 16, letterSpacing: 1.1),
        ),
        const SizedBox(width: 16),
        Text(
          formatEthiopiaClock(DateTime.now()),
          style: AppText.meta.copyWith(
            color: AppTone.link,
            fontSize: 16,
            letterSpacing: 0.4,
            fontWeight: AppTheme.medium,
          ),
        ),
      ],
    );
  }
}
