import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../data/grievance_files.dart';
import '../data/grievance_voice_mp3.dart';

/// Voice recording card used on grievance details. A saved clip is optional
/// and, when present, lets the farmer continue without a typed description.
class GrievanceVoiceNote extends StatefulWidget {
  const GrievanceVoiceNote({
    super.key,
    this.onChanged,
    this.clip,
    this.seconds = 0,
    this.fileName = '',
    this.listenOnly = false,
  });

  /// The saved clip, or null once it is deleted.
  final void Function(Uint8List? bytes, int seconds)? onChanged;

  /// Clip already kept by the form, so the player can return after a step change.
  final Uint8List? clip;
  final int seconds;
  final String fileName;

  /// Review shows the saved clip and play control, without recording again.
  final bool listenOnly;

  @override
  State<GrievanceVoiceNote> createState() => _GrievanceVoiceNoteState();
}

class _GrievanceVoiceNoteState extends State<GrievanceVoiceNote>
    with AutomaticKeepAliveClientMixin {
  _VoicePhase _phase = _VoicePhase.idle;
  int _elapsed = 0;
  int _position = 0;
  bool _playing = false;
  String _notice = '';
  Timer? _timer;
  AudioRecorder? _recorder;
  bool _capturing = false;
  bool _starting = false;
  bool _stopQueued = false;
  StreamSubscription<Uint8List>? _pcmSub;
  List<Uint8List> _pcmChunks = <Uint8List>[];
  int _captureRate = 44100;
  AudioPlayer? _player;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<void>? _completeSub;
  String? _path;
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _restoreClip();
  }

  @override
  void didUpdateWidget(GrievanceVoiceNote oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.listenOnly || _playing) {
      return;
    }
    final Uint8List? clip = widget.clip;
    if (clip == null || clip.isEmpty || identical(clip, _bytes)) {
      return;
    }
    _bytes = clip;
    _path = null;
    _elapsed = widget.seconds == 0 ? _elapsed : widget.seconds;
    _phase = _VoicePhase.ready;
  }

  void _restoreClip() {
    final Uint8List? clip = widget.clip;
    if (clip == null || clip.isEmpty) {
      return;
    }
    _bytes = clip;
    _elapsed = widget.seconds;
    _phase = _VoicePhase.ready;
  }

  @override
  bool get wantKeepAlive =>
      _phase == _VoicePhase.recording || (_bytes != null && _bytes!.isNotEmpty);

  @override
  void dispose() {
    _timer?.cancel();
    _positionSub?.cancel();
    _completeSub?.cancel();
    unawaited(_pcmSub?.cancel().then((_) {}, onError: (_, _) {}));
    final AudioRecorder? recorder = _recorder;
    final AudioPlayer? player = _player;
    _recorder = null;
    _player = null;
    if (recorder != null) {
      unawaited(recorder.dispose().then((_) {}, onError: (_, _) {}));
    }
    if (player != null) {
      unawaited(player.dispose().then((_) {}, onError: (_, _) {}));
    }
    super.dispose();
  }

  Future<void> _releaseRecorder() async {
    final AudioRecorder? recorder = _recorder;
    _recorder = null;
    if (recorder == null) {
      return;
    }
    try {
      await recorder.stop();
    } on Object {
      // A fresh recorder starts the next take.
    }
    try {
      await recorder.dispose();
    } on Object {
      // The next take does not depend on this recorder.
    }
  }

  Future<void> _record() async {
    if (_starting || _phase == _VoicePhase.recording) {
      return;
    }
    _starting = true;
    _stopQueued = false;
    _timer?.cancel();
    try {
      await _player?.stop();
    } on Object {
      // A new take replaces the previous playback.
    }
    await _pcmSub?.cancel();
    _pcmSub = null;
    await _releaseRecorder();
    if (!mounted) {
      _starting = false;
      return;
    }
    setState(() {
      _phase = _VoicePhase.recording;
      _elapsed = 0;
      _position = 0;
      _playing = false;
      _path = null;
      _notice = '';
    });
    updateKeepAlive();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != _VoicePhase.recording) {
        return;
      }
      setState(() => _elapsed += 1);
      if (_elapsed >= 3 * 60) {
        unawaited(_stop());
      }
    });
    _pcmChunks = <Uint8List>[];
    final AudioRecorder recorder = AudioRecorder();
    _recorder = recorder;
    try {
      if (!await recorder.hasPermission()) {
        debugPrint('Grievance voice: microphone permission denied');
        _timer?.cancel();
        _starting = false;
        if (mounted) {
          setState(() {
            _phase = _VoicePhase.idle;
            _notice = AppLocalizations.of(context).grievanceVoiceDenied;
          });
          updateKeepAlive();
        }
        return;
      }
      try {
        final Stream<Uint8List> stream = await recorder.startStream(
          const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: 44100,
            numChannels: 1,
          ),
        );
        _pcmSub = stream.listen(
          (Uint8List chunk) {
            if (chunk.isNotEmpty) {
              _pcmChunks.add(Uint8List.fromList(chunk));
            }
          },
          onError: (Object error) {
            debugPrint('Grievance voice chunk failed: $error');
          },
        );
        _capturing = true;
        _captureRate = 44100;
        debugPrint('Grievance voice recording');
      } on Object catch (error) {
        debugPrint('Grievance voice stream failed: $error');
        final String path =
            '${(await getTemporaryDirectory()).path}/grievance-voice-${DateTime.now().millisecondsSinceEpoch}.wav';
        await recorder.start(
          const RecordConfig(
            encoder: AudioEncoder.wav,
            sampleRate: 44100,
            numChannels: 1,
          ),
          path: path,
        );
        _capturing = true;
        _captureRate = 44100;
        _path = path;
        debugPrint('Grievance voice recording file $path');
      }
    } on Object catch (error) {
      debugPrint('Grievance voice failed to start: $error');
      _timer?.cancel();
      _capturing = false;
      if (mounted) {
        setState(() {
          _phase = _VoicePhase.idle;
          _notice = AppLocalizations.of(context).grievanceVoiceEmpty;
        });
        updateKeepAlive();
      }
    }
    _starting = false;
    if (_stopQueued) {
      _stopQueued = false;
      await _stop();
    }
  }

  Future<void> _stop() async {
    if (_starting) {
      _stopQueued = true;
      return;
    }
    _timer?.cancel();
    String? path = _path;
    final bool captured = _capturing;
    _capturing = false;
    Uint8List? bytes;
    if (captured) {
      try {
        path = await _recorder?.stop() ?? path;
      } on Object catch (error) {
        debugPrint('Grievance voice stop failed: $error');
        path = _path;
      }
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await _pcmSub?.cancel();
      _pcmSub = null;
      try {
        await _recorder?.dispose();
      } on Object {
        // The file is already closed. Playback needs the session released.
      }
      _recorder = null;
      final Uint8List pcm = _joinPcm(_pcmChunks);
      _pcmChunks = <Uint8List>[];
      if (pcm.isNotEmpty) {
        bytes = grievanceWavFromPcm(pcm, sampleRate: _captureRate, channels: 1);
        debugPrint('Grievance voice captured ${pcm.length} pcm bytes');
      } else {
        bytes = await _readClip(path);
        debugPrint('Grievance voice file ${bytes?.length ?? 0} bytes at $path');
      }
      if (bytes != null && bytes.isNotEmpty) {
        final Uint8List recorded = bytes;
        final Uint8List? mp3 = await grievanceWavToMp3(recorded).timeout(
          const Duration(seconds: 20),
          onTimeout: () {
            debugPrint(
              'Grievance voice MP3 encode timed out; WAV will be sent',
            );
            return null;
          },
        );
        if (!mounted) {
          return;
        }
        if (mp3 != null && mp3.isNotEmpty) {
          bytes = mp3;
          path = await _writeClip(mp3, 'mp3') ?? path;
          debugPrint(
            'Grievance voice ready: voice-note.mp3 (${mp3.length} bytes)',
          );
        } else {
          bytes = recorded;
          path =
              await _writeClip(
                recorded,
                grievanceAudioExtension(recorded) == 'wav' ? 'wav' : 'mp3',
              ) ??
              path;
          debugPrint(
            'Grievance voice ready: voice-note (${recorded.length} bytes)',
          );
        }
      } else {
        debugPrint('Grievance voice stopped with no audio');
      }
    } else {
      await _releaseRecorder();
    }
    if (!mounted) {
      return;
    }
    final bool saved = bytes != null && bytes.isNotEmpty;
    setState(() {
      _phase = saved ? _VoicePhase.ready : _VoicePhase.idle;
      _path = path;
      _bytes = saved ? bytes : null;
      _position = 0;
      _playing = false;
      _notice = saved || !captured
          ? ''
          : AppLocalizations.of(context).grievanceVoiceEmpty;
    });
    updateKeepAlive();
    widget.onChanged?.call(saved ? bytes : null, saved ? _elapsed : 0);
  }

  Uint8List _joinPcm(List<Uint8List> chunks) {
    final int total = chunks.fold<int>(
      0,
      (int sum, Uint8List chunk) => sum + chunk.length,
    );
    if (total == 0) {
      return Uint8List(0);
    }
    final Uint8List pcm = Uint8List(total);
    int offset = 0;
    for (final Uint8List chunk in chunks) {
      pcm.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }
    return pcm;
  }

  Future<String?> _writeClip(Uint8List bytes, String extension) async {
    try {
      final File file = File(
        '${(await getTemporaryDirectory()).path}/grievance-voice-${DateTime.now().millisecondsSinceEpoch}.$extension',
      );
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } on Object {
      return null;
    }
  }

  Future<Uint8List?> _readClip(String? path) async {
    if (path == null || path.isEmpty) {
      return null;
    }
    final String filePath = path.startsWith('file://')
        ? path.substring('file://'.length)
        : path;
    try {
      final File file = File(filePath);
      if (!file.existsSync() || file.lengthSync() == 0) {
        return null;
      }
      return await file.readAsBytes();
    } on Object {
      return null;
    }
  }

  String? _filePath(String? path) {
    if (path == null || path.isEmpty) {
      return null;
    }
    return path.startsWith('file://') ? path.substring('file://'.length) : path;
  }

  Future<String?> _clipFile() async {
    final String? saved = _filePath(_path);
    if (saved != null) {
      final File file = File(saved);
      if (file.existsSync() && file.lengthSync() > 0) {
        return saved;
      }
    }
    final Uint8List? bytes = _bytes;
    if (bytes == null || bytes.isEmpty) {
      return null;
    }
    try {
      final String extension = grievanceAudioExtension(bytes) == 'wav'
          ? 'wav'
          : 'mp3';
      final File file = File(
        '${(await getTemporaryDirectory()).path}/grievance-voice-play.$extension',
      );
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } on Object {
      return null;
    }
  }

  void _watch(AudioPlayer player) {
    _positionSub ??= player.onPositionChanged.listen((Duration position) {
      if (!mounted) {
        return;
      }
      setState(() => _position = position.inSeconds);
    });
    _completeSub ??= player.onPlayerComplete.listen((_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _playing = false;
        _position = 0;
      });
    });
  }

  Future<void> _toggle() async {
    final AudioPlayer player = _player ??= AudioPlayer();
    _watch(player);
    if (_playing) {
      try {
        await player.pause();
      } on Object {
        // The button returns to play even if pause fails.
      }
      if (mounted) {
        setState(() => _playing = false);
      }
      return;
    }
    final String? filePath = await _clipFile();
    if (!mounted || filePath == null) {
      return;
    }
    try {
      await player.setPlayerMode(PlayerMode.mediaPlayer);
      try {
        await player.setAudioContext(
          AudioContext(
            iOS: AudioContextIOS(category: AVAudioSessionCategory.playback),
            android: const AudioContextAndroid(
              isSpeakerphoneOn: true,
              audioMode: AndroidAudioMode.normal,
              contentType: AndroidContentType.speech,
              usageType: AndroidUsageType.media,
              audioFocus: AndroidAudioFocus.gain,
            ),
          ),
        );
      } on Object {
        // Playback still starts if the session was already set.
      }
      await player.setVolume(1);
      await player.setReleaseMode(ReleaseMode.stop);
      if (player.state == PlayerState.paused) {
        await player.resume();
      } else {
        await player.play(
          DeviceFileSource(filePath),
          volume: 1,
          mode: PlayerMode.mediaPlayer,
          position: Duration(seconds: _position),
        );
      }
      if (mounted) {
        setState(() => _playing = true);
      }
    } on Object catch (error) {
      debugPrint('Grievance voice playback failed: $error');
      if (mounted) {
        setState(() => _playing = false);
      }
    }
  }

  Future<void> _delete() async {
    _timer?.cancel();
    await _positionSub?.cancel();
    await _completeSub?.cancel();
    _positionSub = null;
    _completeSub = null;
    final AudioPlayer? player = _player;
    _player = null;
    if (player != null) {
      try {
        await player.stop();
      } on Object {
        // Clearing the note does not depend on the player.
      }
      unawaited(player.dispose().then((_) {}, onError: (_, _) {}));
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _phase = _VoicePhase.idle;
      _elapsed = 0;
      _position = 0;
      _playing = false;
      _path = null;
      _bytes = null;
      _notice = '';
    });
    updateKeepAlive();
    widget.onChanged?.call(null, 0);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (widget.listenOnly && (_bytes == null || _bytes!.isEmpty)) {
      return const SizedBox.shrink();
    }
    final String name = widget.fileName.trim().isNotEmpty
        ? widget.fileName.trim()
        : (_bytes == null ? '' : grievanceVoiceFileName(_bytes!));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTone.card,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: AppColors.cardShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.grievanceVoiceRecording, style: AppText.section),
            if (!widget.listenOnly) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                l10n.grievanceVoiceBody,
                style: AppText.listSubtitle.copyWith(fontSize: 14, height: 1.4),
              ),
            ],
            const SizedBox(height: 14),
            switch (_phase) {
              _VoicePhase.idle => _RecordButton(
                label: l10n.grievanceRecordVoice,
                mic: true,
                onTap: _record,
              ),
              _VoicePhase.recording => Row(
                children: <Widget>[
                  const Icon(
                    Icons.circle,
                    color: AppColors.priceDown,
                    size: 12,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${l10n.grievanceVoiceRecordingNow} ${_clock(_elapsed)}',
                      overflow: TextOverflow.ellipsis,
                      style: AppText.listTitle.copyWith(fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _RecordButton(label: l10n.grievanceVoiceStop, onTap: _stop),
                ],
              ),
              _VoicePhase.ready => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (name.isNotEmpty) ...<Widget>[
                    Text(name, style: AppText.listTitle.copyWith(fontSize: 14)),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: <Widget>[
                      Expanded(child: _playerBar(l10n)),
                      if (!widget.listenOnly) ...<Widget>[
                        const SizedBox(width: 8),
                        _RecordButton(
                          label: l10n.grievanceVoiceDelete,
                          onTap: _delete,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            },
            if (_notice.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _notice,
                style: AppText.listSubtitle.copyWith(
                  color: AppColors.error,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _playerBar(AppLocalizations l10n) {
    final int total = _elapsed == 0 ? 1 : _elapsed;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.statusFill,
        borderRadius: const BorderRadius.all(Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: <Widget>[
            GestureDetector(
              onTap: _toggle,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  _playing ? Icons.pause : Icons.play_arrow,
                  color: AppTone.ink,
                  semanticLabel: _playing
                      ? l10n.grievanceVoicePause
                      : l10n.grievanceVoicePlay,
                ),
              ),
            ),
            Flexible(
              child: Text(
                '${_clock(_position)} / ${_clock(_elapsed)}',
                overflow: TextOverflow.ellipsis,
                style: AppText.listTitle.copyWith(fontSize: 12),
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (TapDownDetails details) {
                  final RenderBox? box =
                      context.findRenderObject() as RenderBox?;
                  final double width = box?.size.width ?? 1;
                  final double factor = (details.localPosition.dx / width)
                      .clamp(0, 1);
                  final int seconds = (factor * total).round();
                  setState(() => _position = seconds);
                  _player?.seek(Duration(seconds: seconds));
                },
                child: SizedBox(
                  height: 24,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: <Widget>[
                      const ColoredBox(
                        color: AppColors.buttonBorder,
                        child: SizedBox(height: 3, width: double.infinity),
                      ),
                      FractionallySizedBox(
                        widthFactor: (_position / total).clamp(0, 1),
                        child: const ColoredBox(
                          color: AppColors.textPrimary,
                          child: SizedBox(height: 3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _VoicePhase { idle, recording, ready }

class _RecordButton extends StatelessWidget {
  const _RecordButton({
    required this.label,
    required this.onTap,
    this.mic = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool mic;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTone.card,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          border: Border.all(color: AppColors.buttonFill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (mic) ...<Widget>[
                const Icon(
                  Icons.mic_none,
                  color: AppColors.buttonFill,
                  size: 18,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppText.listTitle.copyWith(
                  fontSize: 14,
                  color: AppColors.buttonFill,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _clock(int seconds) {
  final int minutes = seconds ~/ 60;
  final int rest = seconds % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}
