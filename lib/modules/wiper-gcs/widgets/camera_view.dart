import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/recording_service.dart';
import '../../../ui/app_theme.dart';
import '../../../ui/gcs_widgets.dart';
import 'exo_stream_view.dart';

class RecordSessionState {
  final List<String> chunkPaths = [];

  FFmpegSession? session;
  String url = '';
  DateTime? chunkStartTime;
  Duration accumulatedTime = Duration.zero;
  bool isRecording = false;
  bool isPaused = false;
  String currentFilePath = '';
  bool holdSave = false;
  // seperate file
  int generation = 0;
}

class GlobalRecordingManager {
  static final Map<String, RecordSessionState> sessions = {};
  static final Set<String> registeredFiles = {};

  static bool isCameraRecording(String url) {
    return sessions.values.any((s) => s.url == url && s.isRecording);
  }

  static Future<void> stopAll() async {
    for (var s in sessions.values) {
      if (s.session != null) {
        await FFmpegKit.cancel(s.session!.getSessionId());
      }
    }
    sessions.clear();
  }
}

/// Per-camera stream state shared by the tile, fullscreen and PiP players.
class _CameraStream {
  /// What should be shown: camera RTSP url, local UDP relay, or '' (nothing,
  /// e.g. while FFmpeg is taking over the camera connection).
  String source = '';

  /// Players that want to show this camera. Only the LAST one plays, because the
  /// camera allows one RTSP client and the relay port allows one UDP reader.
  final List<ExoStreamController> owners = [];
  Timer? retry;

  ExoStreamController? get active => owners.isEmpty ? null : owners.last;
}

/// Decides which native player shows each camera (tile, fullscreen or PiP)
/// and what it shows (RTSP or the recording relay).
class GlobalStreamCache {
  static final Map<String, _CameraStream> _streams = {};

  static _CameraStream _stream(String url) => _streams.putIfAbsent(url, () => _CameraStream());

  /// Camera URLs that currently have at least one player on screen.
  static List<String> get urls =>
      _streams.entries.where((e) => e.value.owners.isNotEmpty).map((e) => e.key).toList();

  static String? get activeStreamUrl {
    final list = urls;
    return list.isEmpty ? null : list.first;
  }

  static String sourceOf(String url) => _streams[url]?.source ?? '';

  /// Register a player for a camera. onTop = take over the stream now
  /// (fullscreen, PiP); onTop: false = wait until the others are closed (tile).
  static void attach(String url, ExoStreamController c, {bool onTop = true}) {
    if (url.isEmpty) return;
    final s = _stream(url);
    if (s.owners.contains(c)) return;
    c.onError = (msg) => _onError(url, c, msg);

    if (!onTop && s.owners.isNotEmpty) {
      s.owners.insert(0, c);
      return;
    }
    final prev = s.active;
    s.owners.add(c);
    if (prev != null) prev.stop();
    _playActive(url, delayed: prev != null);
  }

  /// Unregister a player; if it was showing the stream, the next one takes over.
  static void detach(String url, ExoStreamController c) {
    final s = _streams[url];
    if (s == null || !s.owners.contains(c)) return;
    final wasActive = s.active == c;
    s.owners.remove(c);
    if (wasActive) {
      s.retry?.cancel();
      c.stop();
      _playActive(url, delayed: true);
    }
  }

  /// Change what a camera shows (RTSP, relay, or '' to release the camera).
  static void setSource(String url, String src) {
    if (url.isEmpty) return;
    final s = _stream(url);
    s.retry?.cancel();
    s.source = src;
    final a = s.active;
    if (a == null) return;
    if (src.isEmpty) {
      a.stop();
    } else {
      a.play(src);
    }
  }
  // home screen video
  static void promote(String url, ExoStreamController c) {
  final s = _streams[url];
  if (s == null || !s.owners.contains(c) || s.active == c) return;
  final prev = s.active;
  s.owners.remove(c);
  s.owners.add(c);
  prev?.stop();
  _playActive(url, delayed: true);
}

  static Future<Uint8List?> snapshot(String url) async => _streams[url]?.active?.snapshot();

  static void _playActive(String url, {required bool delayed}) {
    final s = _streams[url];
    if (s == null) return;
    // Short delay lets the previous player release the RTSP session / UDP port
    Future.delayed(Duration(milliseconds: delayed ? 500 : 0), () {
      final a = s.active;
      if (a != null && s.source.isNotEmpty) a.play(s.source);
    });
  }

  /// ExoPlayer only reports real failures (not decoder warnings), so a simple retry is safe.
  static void _onError(String url, ExoStreamController c, String msg) {
    debugPrint('Stream error [$url]: $msg');
    final s = _streams[url];
    if (s == null || s.active != c || s.source.isEmpty) return;
    final failed = s.source;
    s.retry?.cancel();
    s.retry = Timer(const Duration(seconds: 2), () {
      if (s.active == c && s.source == failed) c.play(failed);
    });
  }

  static Future<void> releaseAll() async {
    if (GlobalRecordingManager.sessions.values.any((s) => s.isRecording)) return;
    _streams.removeWhere((_, s) => s.owners.isEmpty);
    await FlutterForegroundTask.stopService();
  }
}

class CameraView extends StatefulWidget {
  final String url;
  final String label;
  final String taskName;
  final int faceNumber;
  final Function(String, DateTime, String, bool, String)? onSnapshot;
  final Function(String, DateTime, String)? onVideoRecorded;
  final bool visible;
  // record btn
  final bool showControls;
    
  // final bool recordBtn;

  const CameraView({
    super.key,
    required this.url,
    required this.label,
    required this.taskName,
    this.faceNumber = 1,
    this.onSnapshot,
    this.onVideoRecorded,
    // home screen video
    this.visible = true,
    // record btn
    this.showControls = true,

  });


  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> with AutomaticKeepAliveClientMixin {
  // Native players for the small tile and fullscreen. GlobalStreamCache decides
  // which one (or the PiP window) is allowed to show the stream at any moment.
  final ExoStreamController _exoSmall = ExoStreamController();
  final ExoStreamController _exoFs = ExoStreamController();

  final ValueNotifier<bool> _isRecording = ValueNotifier(false);
  final ValueNotifier<bool> _isPaused = ValueNotifier(false);
  final ValueNotifier<String> _timerText = ValueNotifier("00:00:00");

  bool _isTakingSnap = false;

  Timer? _uiTimer;
  Timer? _chunkScannerTimer;

  int get _relayPort => widget.label.endsWith('A') ? 6001 : 6002;
  // FFmpeg side (sender)
  String get _relayOutUrl => 'udp://127.0.0.1:$_relayPort?pkt_size=1316';
  // ExoPlayer side (receiver) – plain URL, exactly like the Kotlin app
  String get _relayUrl => 'udp://127.0.0.1:$_relayPort';

  String get _basePrefix {
    final safeTaskName = widget.taskName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
    final safeCamLabel = widget.label.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
    return '${safeTaskName}_Face_${widget.faceNumber}_${safeCamLabel}_vid';
  }

  RecordSessionState get session {
    if (!GlobalRecordingManager.sessions.containsKey(widget.label)) {
      GlobalRecordingManager.sessions[widget.label] = RecordSessionState();
    }
    return GlobalRecordingManager.sessions[widget.label]!;
  }

  @override
  bool get wantKeepAlive => true;

      // home screen video
    @override
void didUpdateWidget(covariant CameraView old) {
  super.didUpdateWidget(old);
  if (widget.visible && !old.visible && widget.url.isNotEmpty) {
    GlobalStreamCache.promote(widget.url, _exoSmall);
  }
}


  @override
  void initState() {
    super.initState();
    _recoverRecordingState();
    _startTimers();


    if (widget.url.isNotEmpty) {
      final s = session;
      final recordingThisCam = s.isRecording && s.url == widget.url;
      if (!recordingThisCam && GlobalStreamCache.sourceOf(widget.url).isEmpty) {
        GlobalStreamCache.setSource(widget.url, widget.url);
      }
      // Bottom of the stack: if PiP/fullscreen already shows this camera, it keeps it.
      GlobalStreamCache.attach(widget.url, _exoSmall, onTop: widget.visible);
      
    }
  }

  /// Changes what this camera shows in whichever player is active (tile, fullscreen or PiP).
  void _setSource(String src) => GlobalStreamCache.setSource(widget.url, src);

  // ───────────────────────────── Timers / files ─────────────────────────────

  void _startTimers() {
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final s = session;
      if (s.isRecording) {
        Duration d = s.accumulatedTime;
        if (!s.isPaused && s.chunkStartTime != null) {
          d += DateTime.now().difference(s.chunkStartTime!);
        }
        String h = d.inHours.toString().padLeft(2, '0');
        String m = (d.inMinutes % 60).toString().padLeft(2, '0');
        String sec = (d.inSeconds % 60).toString().padLeft(2, '0');
        _timerText.value = "$h:$m:$sec";
      }
    });

    _chunkScannerTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (session.isRecording) {
        await _registerCompletedChunks();
      }
    });
  }

  void _recoverRecordingState() {
    final s = session;
    if ((s.isRecording || s.isPaused) && s.url == widget.url) {
      _isRecording.value = s.isRecording;
      _isPaused.value = s.isPaused;
    }
  }

  Future<Directory> get _targetDir async {
    Directory? baseDir;
    if (Platform.isAndroid) {
      baseDir = await getExternalStorageDirectory();
    }
    baseDir ??= await getApplicationDocumentsDirectory();

    final dir = Directory('${baseDir.path}/VividGCS_Videos');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<int> _getNextSequenceNumber(String dirPath) async {
    final dir = Directory(dirPath);
    int maxNum = -1;
    if (await dir.exists()) {
      final files = dir.listSync();
      for (var file in files) {
        final name = file.path.split(Platform.pathSeparator).last;
        if (name.startsWith(_basePrefix) && name.endsWith('.ts')) {
          final match = RegExp(r'_(\d{3})\.ts$').firstMatch(name);
          if (match != null) {
            final num = int.tryParse(match.group(1)!) ?? -1;
            if (num > maxNum) maxNum = num;
          }
        }
      }
    }
    return maxNum + 1;
  }

  Future<void> _registerCompletedChunks({bool force = false}) async {
    if(!force && session.holdSave) return;
    try {
      final dir = await _targetDir;
      if (!await dir.exists()) return;
      final files = dir.listSync();

      final currentActiveFile = session.currentFilePath;

      List<File> matchedFiles = [];
      for (var file in files) {
        final name = file.path.split(Platform.pathSeparator).last;
        if (name.contains(_basePrefix) && name.endsWith('.ts')) {
          if (file.path != currentActiveFile) {
            matchedFiles.add(File(file.path));
          }
        }
      }

      matchedFiles.sort((a, b) => a.path.compareTo(b.path));

      for (var file in matchedFiles) {
        if (!GlobalRecordingManager.registeredFiles.contains(file.path)) {
          final length = await file.length();
          if (length > 0) {
            try {
              widget.onVideoRecorded?.call(
                file.path,
                file.lastModifiedSync(),
                widget.label,
              );
              GlobalRecordingManager.registeredFiles.add(file.path);

              if (mounted) {
                final mb = (length / (1024 * 1024)).toStringAsFixed(2);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('✅ SCANNER SAVED: $mb MB'), backgroundColor: Colors.green),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('❌ DB ERROR (Scanner): $e'),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 10),
                  ),
                );
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Scanner Error: $e");
    }
  }

  // ─────────────────────────────── Recording ───────────────────────────────

  Future<void> _startOrResumeRecording({VoidCallback? updateDialog}) async {
    // record btn
    // final bool showRecordBtn;
    
    final s = session;
    if (s.isRecording && !s.isPaused) return;
// seperate file
    if (!s.isRecording) {        // fresh start, not a resume
      s.chunkPaths.clear();
      s.accumulatedTime = Duration.zero;
}

    try {
      if (Platform.isAndroid) {
        if (await FlutterForegroundTask.checkNotificationPermission() != NotificationPermission.granted) {
          await FlutterForegroundTask.requestNotificationPermission();
        }
        if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
          await FlutterForegroundTask.requestIgnoreBatteryOptimization();
        }
      }

      final dir = await _targetDir;
      final startNum = await _getNextSequenceNumber(dir.path);

      if (!await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.startService(
          notificationTitle: 'Vivid GCS Recording',
          notificationText: 'Background stream active...',
          callback: startCallback,
        );
      }

      s.url = widget.url;
      s.chunkStartTime = DateTime.now();
      s.isRecording = true;
      s.isPaused = false;
      s.holdSave = true;
      _isRecording.value = true;
      _isPaused.value = false;

      // Same sequence as the Kotlin app:
      // 1. drop the direct RTSP view so FFmpeg is the only camera client
      _setSource('');
      await Future.delayed(const Duration(milliseconds: 100));

      // 2. start FFmpeg (file + local UDP relay)
      _spawnFFmpegProcess(s, startNum);

      // 3. after 2.5 s, show the relay (also works if PiP is showing this camera)
      // final relay = _relayUrl;
      // Future.delayed(const Duration(milliseconds: 2500), () {
      //   if (s.isRecording && !s.isPaused) _setSource(relay);
      // });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.label} Recording Started', style: GoogleFonts.jetBrainsMono(fontSize: 12)),
            backgroundColor: AppTheme.green,
          ),
        );
      }
      updateDialog?.call();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: AppTheme.red),
        );
      }
    }
  }

  // void _spawnFFmpegProcess(RecordSessionState s, int currentStartNum) async {
  //   if (!s.isRecording || s.isPaused) return;

  //   final dir = await _targetDir;
  //   final String currentFilePath =
  //       '${dir.path}/${_basePrefix}_${currentStartNum.toString().padLeft(3, '0')}.ts';
  //   s.currentFilePath = currentFilePath;

  //   final List<String> arguments = [
  //     '-y',
  //     '-timeout', '10000000',
  //     '-rtsp_transport', 'tcp',
  //     // '-fflags', '+genpts+discardcorrupt',
  //     '-fflags', '+genpts+discardcorrupt+nobuffer',
  //     '-flags', 'low_delay',
  //     '-probesize', '32768',
  //     '-analyzeduration', '0',
  //     '-i', widget.url,

  //     // Output 1: local preview relay
  //     '-map', '0:v', '-c:v', 'copy', '-an',
  //     '-bsf:v', 'dump_extra',
  //     '-f', 'mpegts',
  //     '-mpegts_flags', '+resend_headers',
  //     '-pat_period', '0.1',
  //     '-flush_packets', '1',
  //     '-muxdelay', '0',
  //     '-muxpreload', '0',
  //     _relayOutUrl,

  //     // Output 2: file
  //     '-map', '0:v', '-c:v', 'copy', '-an',
  //     '-f', 'mpegts',
  //     currentFilePath,
  //   ];

  //   final relayReady = Completer<void>();
  //   try {
  //     s.session = await FFmpegKit.executeWithArgumentsAsync(arguments, (finishedSession) async {
  //       final returnCode = await finishedSession.getReturnCode();
  //       if (returnCode != null && !returnCode.isValueSuccess() && !returnCode.isValueCancel()) {
  //         final logs = await finishedSession.getLogsAsString();
  //         debugPrint("FFMPEG LOG: $logs");
  //         if (mounted) {
  //           ScaffoldMessenger.of(context).showSnackBar(
  //             SnackBar(
  //               content: Text('CRASH: ${logs?.split('\n').last ?? "Error"}'),
  //               backgroundColor: Colors.red,
  //               duration: const Duration(seconds: 10),
  //             ),
  //           );
  //         }
  //       }

  //       await Future.delayed(const Duration(seconds: 1));

  //       final file = File(currentFilePath);
  //       if (await file.exists()) {
  //         final length = await file.length();
  //         if (length > 0 && !s.holdSave && !GlobalRecordingManager.registeredFiles.contains(currentFilePath)) {
  //           try {
  //             widget.onVideoRecorded?.call(currentFilePath, DateTime.now(), widget.label);
  //             GlobalRecordingManager.registeredFiles.add(currentFilePath);

  //             if (mounted) {
  //               final mb = (length / (1024 * 1024)).toStringAsFixed(2);
  //               ScaffoldMessenger.of(context).showSnackBar(
  //                 SnackBar(
  //                   content: Text('✅ DB SAVED: $mb MB'),
  //                   backgroundColor: Colors.green,
  //                   duration: const Duration(seconds: 5),
  //                 ),
  //               );
  //             }
  //           } catch (e) {
  //             if (mounted) {
  //               ScaffoldMessenger.of(context).showSnackBar(
  //                 SnackBar(
  //                   content: Text('❌ DB ERROR: $e'),
  //                   backgroundColor: Colors.red,
  //                   duration: const Duration(seconds: 10),
  //                 ),
  //               );
  //             }
  //           }
  //         }
  //       }

  //       // Auto-restart if the camera link dropped while still recording
  //       if (s.isRecording && !s.isPaused) {
  //         await Future.delayed(const Duration(seconds: 1));
  //         final nextNum = await _getNextSequenceNumber(dir.path);
  //         _spawnFFmpegProcess(s, nextNum);
  //         // final relay = _relayUrl;
  //         // Future.delayed(const Duration(milliseconds: 2500), () {
  //         //   if (s.isRecording && !s.isPaused) _setSource(relay);
  //         // });
  //       }
  //     },
  //     null, // log callback
  //   (stats) {
  //     if ((stats.getSize() > 0 || stats.getVideoFrameNumber() > 0) &&
  //         !relayReady.isCompleted) {
  //       relayReady.complete();
  //     }
  //   },
  // );

  // // relayReady.future
  // //     .timeout(const Duration(seconds: 6), onTimeout: () {})
  // //     .then((_) {
  // //   if (s.isRecording && !s.isPaused) _setSource(_relayUrl);
  // // }
      
  // //     );
  // Future.delayed(const Duration(milliseconds: 300), () {
  //       if (s.isRecording && !s.isPaused) _setSource(_relayUrl);
  //     });
  //   } catch (e) {
  //     debugPrint("FATAL DART ERROR: $e");
  //   }
  // }

  // 480p @ 15 fps
static const int outH = 480;
static int outFps = 15;
static int keyInt = outFps; // keyframe every 1 second

void _spawnFFmpegProcess(RecordSessionState s, int currentStartNum) async {
  if (!s.isRecording || s.isPaused) return;
  // seperate file
  final myGen = s.generation;

  final dir = await _targetDir;
  final String currentFilePath =
      '${dir.path}/${_basePrefix}_${currentStartNum.toString().padLeft(3, '0')}.ts';
  s.currentFilePath = currentFilePath;
  // seperate file
  s.chunkPaths.add(currentFilePath);

  final List<String> arguments = [
    '-y',

    // ---------- INPUT ----------
    '-timeout', '10000000',
    '-rtsp_transport', 'tcp',
    // Give the decoder enough data to read SPS/PPS properly.
    // (tiny probesize/analyzeduration is fine for -c copy, NOT for transcoding)
    '-probesize', '1000000',
    '-analyzeduration', '1000000',
    // No discardcorrupt / nobuffer here: they cause broken reference frames
    '-fflags', '+genpts',
    // OPTIONAL hardware decode if software decode is too slow:
    // '-c:v', 'h264_mediacodec',
    '-i', widget.url,

    // ---------- VIDEO FILTER ----------
    '-map', '0:v:0',
    '-an',
    '-vf', 'scale=-2:$outH:flags=fast_bilinear,fps=$outFps,format=yuv420p',

    // ---------- ENCODER ----------
    '-c:v', 'libx264',
    '-preset', 'ultrafast',
    '-tune', 'zerolatency',
    '-profile:v', 'baseline',
    '-level', '3.1',
    '-b:v', '800k',
    '-maxrate', '850k',
    '-bufsize', '1700k',
    '-g', '$keyInt',
    '-keyint_min', '$keyInt',
    '-sc_threshold', '0',
    '-bf', '0',
    // SPS/PPS before every keyframe so the relay player can join anytime
    '-x264-params', 'repeat-headers=1:scenecut=0',
    '-fps_mode', 'cfr',

    // ---------- OUTPUTS ----------
    '-f', 'tee',
    '[f=mpegts]$currentFilePath|'
        '[f=mpegts:onfail=ignore:mpegts_flags=+resend_headers:pat_period=0.1:flush_packets=1]$_relayOutUrl',
  ];
// void _spawnFFmpegProcess(RecordSessionState s, int currentStartNum) async {
//     if (!s.isRecording || s.isPaused) return;

//     final dir = await _targetDir;
//     final String currentFilePath =
//         '${dir.path}/${_basePrefix}_${currentStartNum.toString().padLeft(3, '0')}.ts';
//     s.currentFilePath = currentFilePath;

//     // 1. Set FPS to 15
//     const int w = 854;
//     const int h = 480;
//     const int fps = 15; 

//     final List<String> arguments = [
//       '-y',
//       '-timeout', '10000000',
//       '-rtsp_transport', 'tcp',
//       '-fflags', '+genpts+discardcorrupt+nobuffer',
//       '-flags', 'low_delay',
//       '-probesize', '32768',
//       '-analyzeduration', '0',
//       '-i', widget.url,

//       '-map', '0:v',
//       '-an',
//       '-vf', 'scale=$w:$h,fps=$fps',
//       '-c:v', 'libx264',
      
//       // 2. Improve compression efficiency without causing CPU lag
//       '-preset', 'veryfast',   
//       '-tune', 'zerolatency',
//       '-profile:v', 'main',    
//       '-pix_fmt', 'yuv420p',
      
//       // 3. Throttle bitrate to hit ~400-450MB per hour
//       '-b:v', '850k',          
//       '-maxrate', '1000k',     
//       '-bufsize', '2000k',     
      
//       // 4. Update keyframe interval to match the new 15 FPS (1 keyframe per second)
//       '-g', '15',              
//       '-keyint_min', '15',
//       '-bf', '0',

//       '-f', 'tee',
//       '[f=mpegts]$currentFilePath|'
//           '[f=mpegts:mpegts_flags=+resend_headers:pat_period=0.1:flush_packets=1]$_relayOutUrl',
//     ];
    

  final relayReady = Completer<void>();
  try {
    s.session = await FFmpegKit.executeWithArgumentsAsync(
      arguments,
      (finishedSession) async {
        final returnCode = await finishedSession.getReturnCode();
        if (returnCode != null && !returnCode.isValueSuccess() && !returnCode.isValueCancel()) {
          final logs = await finishedSession.getLogsAsString();
          debugPrint("FFMPEG LOG: $logs");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('CRASH: ${logs?.split('\n').last ?? "Error"}'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 10),
              ),
            );
          }
        }

        await Future.delayed(const Duration(seconds: 1));

        final file = File(currentFilePath);
        if (await file.exists()) {
          final length = await file.length();
          if (length > 0 &&
              !s.holdSave &&
              !GlobalRecordingManager.registeredFiles.contains(currentFilePath)) {
            try {
              widget.onVideoRecorded?.call(currentFilePath, DateTime.now(), widget.label);
              GlobalRecordingManager.registeredFiles.add(currentFilePath);

              if (mounted) {
                final mb = (length / (1024 * 1024)).toStringAsFixed(2);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✅ DB SAVED: $mb MB'),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('❌ DB ERROR: $e'),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 10),
                  ),
                );
              }
            }
          }
        }

        // Auto-restart if the camera link dropped while still recording
        // seperate file
        if (s.isRecording && !s.isPaused && s.generation == myGen) {
          await Future.delayed(const Duration(seconds: 1));
          final nextNum = await _getNextSequenceNumber(dir.path);
          _spawnFFmpegProcess(s, nextNum);
        }
      },
      null, // log callback
      (stats) {
        // First encoded frames are out -> relay is about to carry video
        if ((stats.getSize() > 0 || stats.getVideoFrameNumber() > 0) &&
            !relayReady.isCompleted) {
          relayReady.complete();
        }
      },
    );

    // Wait for real output (max 8 s), then give the first keyframe a moment
    relayReady.future
        .timeout(const Duration(seconds: 8), onTimeout: () {})
        .then((_) async {
      await Future.delayed(const Duration(milliseconds: 600));
      if (s.isRecording && !s.isPaused) _setSource(_relayUrl);
    });
  } catch (e) {
    debugPrint("FATAL DART ERROR: $e");
  }
}

// // If pause it is storing video as seperate file
Future<void> _mergeSessionChunks(RecordSessionState s) async {
  final dir = await _targetDir;
  final listFile = File('${dir.path}/${_basePrefix}_concat.txt');
  final tmpOut = '${dir.path}/${_basePrefix}_merged.part';

  // clean leftovers from a previous crash
  if (await listFile.exists()) await listFile.delete();
  if (await File(tmpOut).exists()) await File(tmpOut).delete();

  // final chunks = dir
  //     .listSync()
  //     .whereType<File>()
  //     .where((f) {
  //       final name = f.path.split(Platform.pathSeparator).last;
  //       return name.contains(_basePrefix) &&
  //           name.endsWith('.ts') &&
  //           !GlobalRecordingManager.registeredFiles.contains(f.path);
  //     })
  //     .toList()
  //   ..sort((a, b) => a.path.compareTo(b.path)); // _000, _001, ...

  // for (final c in chunks) {
  //   debugPrint('MERGE chunk ${c.path} ${await c.length()} bytes');
  // }
  // seperate file
    final chunks = <File>[];
  for (final p in s.chunkPaths) {
    final f = File(p);
    if (await f.exists() && await f.length() > 0) chunks.add(f);
  }
  if (chunks.length < 2) return;

  await listFile.writeAsString(chunks.map((c) => "file '${c.path}'").join('\n'));

  final result = await FFmpegKit.executeWithArguments([
    '-y',
    '-f', 'concat',
    '-safe', '0',
    '-i', listFile.path,
    '-c', 'copy',
    '-f', 'mpegts',
    tmpOut,
  ]);

  final rc = await result.getReturnCode();
  if (rc != null && rc.isValueSuccess() && await File(tmpOut).length() > 0) {
    for (final c in chunks) {
      await c.delete();
    }
    await File(tmpOut).rename(chunks.first.path); // keeps the _000.ts name
  } else {
    debugPrint('Merge failed, keeping separate chunks: ${await result.getLogsAsString()}');
    final f = File(tmpOut);
    if (await f.exists()) await f.delete();
  }
  if (await listFile.exists()) await listFile.delete();
}

  Future<void> _pauseRecording({VoidCallback? updateDialog}) async {
    final s = session;
    // separate file
    s.generation++; // stop the current FFmpeg process from restarting
    s.isPaused = true;
    _isPaused.value = true;

    if (s.session != null) {
      await FFmpegKit.cancel(s.session!.getSessionId());
      s.session = null;
    }
    if (s.chunkStartTime != null) {
      s.accumulatedTime += DateTime.now().difference(s.chunkStartTime!);
    }

    // FFmpeg has released the camera; go back to direct RTSP
    await Future.delayed(const Duration(seconds: 1));
    // seperate file
    if(s.isPaused){
    _setSource(widget.url);
    }
    updateDialog?.call();
  }

//   Future<void> _discardUnsavedChunks() async {
//   try {
//     final dir = await _targetDir;
//     for (final f in dir.listSync()) {
//       final name = f.path.split(Platform.pathSeparator).last;
//       if (name.contains(_basePrefix) &&
//           name.endsWith('.ts') &&
//           !GlobalRecordingManager.registeredFiles.contains(f.path)) {
//         await File(f.path).delete();
//       }
//     }
//   } catch (e) {
//     debugPrint('Discard error: $e');
//   }
// }

// seperate file

Future<void> _discardUnsavedChunks(RecordSessionState s) async {
  for (final p in s.chunkPaths) {
    final f = File(p);
    if (await f.exists() && !GlobalRecordingManager.registeredFiles.contains(p)) {
      await f.delete();
    }
  }
}

// seperate file
Future<void> _registerSessionFiles(RecordSessionState s) async {
  for (final p in s.chunkPaths) {
    final file = File(p);
    if (!await file.exists()) continue;
    if (GlobalRecordingManager.registeredFiles.contains(p)) continue;
    final length = await file.length();
    if (length == 0) continue;

    widget.onVideoRecorded?.call(p, file.lastModifiedSync(), widget.label);
    GlobalRecordingManager.registeredFiles.add(p);
  }
}


  Future<void> _stopEntirely({VoidCallback? updateDialog}) async {
    try {
      final s = session;
    //  seperate file  
      s.generation++;
      s.isRecording = false;
      s.isPaused = false;
      _isRecording.value = false;
      _isPaused.value = false;
      _timerText.value = "00:00:00";

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Stopping ${widget.label}...'),
            backgroundColor: AppTheme.amber,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      if (s.session != null) {
        await FFmpegKit.cancel(s.session!.getSessionId());
        s.session = null;
      }

      await Future.delayed(const Duration(seconds: 1));
      _setSource(widget.url);

      await Future.delayed(const Duration(seconds: 1));
      s.currentFilePath = '';
            // pause it is storing video as separate file, so merge them into one file
      await _mergeSessionChunks(s);
      // seperate file
      // await _registerCompletedChunks();

      GlobalRecordingManager.sessions.remove(widget.label);

      if (!GlobalRecordingManager.sessions.values.any((sess) => sess.isRecording)) {
        await FlutterForegroundTask.stopService();
      }

            if (mounted) {
        final save = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: AppTheme.bgPanel,
            title: Text('Recording Stopped', style: TextStyle(color: AppTheme.textHi)),
            content: const Text(
              'Save the recorded video to the database?',
              style: TextStyle(color: Colors.white),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text('SAVE TO DB', style: TextStyle(color: AppTheme.cyan)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text('CANCEL', style: TextStyle(color: AppTheme.textMid)),
              ),
            ],
          ),
        );

        // if (save == true) {
        //   s.holdSave = false;
        //   await _registerCompletedChunks(force: true);
        // } else {
        //   await _discardUnsavedChunks();
        // }
        // seperate file
        if (save == true) {
          s.holdSave = false;
          await _registerSessionFiles(s);
        } else {
          await _discardUnsavedChunks(s);
        }
      }

    } catch (e) {
      debugPrint("Stop error: $e");
    }
    updateDialog?.call();
  }

  // ─────────────────────────────── Snapshot ───────────────────────────────

  Future<void> _takeSnapshot({VoidCallback? updateDialog}) async {
    if (_isTakingSnap || GlobalStreamCache.sourceOf(widget.url).isEmpty) return;
    _isTakingSnap = true;
    if (mounted) setState(() {});
    updateDialog?.call();

    try {
      final bytes = await GlobalStreamCache.snapshot(widget.url);

      _isTakingSnap = false;
      if (mounted) setState(() {});
      updateDialog?.call();

      if (bytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('No video frame yet'), backgroundColor: AppTheme.amber),
          );
        }
        return;
      }

      final dir = await _targetDir;
      final timestamp = DateTime.now();
      final filePath = '${dir.path}/snap_${timestamp.millisecondsSinceEpoch}.png';
      await File(filePath).writeAsBytes(bytes);

      if (mounted) {
        bool isIssue = false;
        final descCtrl = TextEditingController();
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => StatefulBuilder(
            builder: (context, setModalState) => AlertDialog(
              backgroundColor: AppTheme.bgPanel,
              title: Text('Snapshot Captured', style: TextStyle(color: AppTheme.textHi)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: Text('Flag as Maintenance Issue?',
                        style: TextStyle(color: AppTheme.textMid, fontSize: 12)),
                    activeColor: AppTheme.red,
                    value: isIssue,
                    onChanged: (v) => setModalState(() => isIssue = v),
                  ),
                  if (isIssue)
                    TextField(
                      controller: descCtrl,
                      style: TextStyle(color: AppTheme.textHi, fontSize: 12),
                      decoration: InputDecoration(
                        hintText: "Describe the damage/issue...",
                        hintStyle: TextStyle(color: AppTheme.textLo),
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.onSnapshot?.call(filePath, timestamp, widget.label, isIssue, descCtrl.text);
                  },
                  child: Text('SAVE TO DB', style: TextStyle(color: AppTheme.cyan)),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      _isTakingSnap = false;
      if (mounted) setState(() {});
      updateDialog?.call();
    }
  }

  // ─────────────────────────────── UI ───────────────────────────────

  Widget _buildRecordingControls(VoidCallback updateState) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isRecording,
      builder: (context, isRec, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _isPaused,
          builder: (context, isPau, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isRec && !isPau)
                  GestureDetector(
                    onTap: () => _startOrResumeRecording(updateDialog: updateState),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 16),
                    ),
                  )
                else ...[
                  GestureDetector(
                    onTap: () => _stopEntirely(updateDialog: updateState),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: Icon(Icons.stop_rounded, color: AppTheme.red, size: 16),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      if (isRec && !isPau) {
                        _pauseRecording(updateDialog: updateState);
                      } else {
                        _startOrResumeRecording(updateDialog: updateState);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isPau ? AppTheme.amber : Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPau ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        color: Colors.black,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showFloatingScreen() async {
    // Hand the stream over to the fullscreen player (camera/relay allow only one reader)
    GlobalStreamCache.attach(widget.url, _exoFs);

    await showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.95),
      barrierDismissible: true,
      barrierLabel: 'LiveFeed',
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (ctx, anim1, anim2) {
        return SafeArea(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: StatefulBuilder(
              builder: (context, setDialogState) {
                return Stack(
                  children: [
                    Center(
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: ExoStreamView(controller: _exoFs, cover: false),
                      ),
                    ),
                    Positioned(
                      top: 16,
                      right: 16,
                      child: IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white, size: 36),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    Positioned(
                      top: 24,
                      left: 24,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCard.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.cyan),
                            ),
                            child: Text(
                              '${widget.label} (LIVE)',
                              style: GoogleFonts.jetBrainsMono(color: AppTheme.cyan, fontWeight: FontWeight.bold),
                            ),
                          ),
                          ValueListenableBuilder<bool>(
                            valueListenable: _isRecording,
                            builder: (context, isRec, _) {
                              return ValueListenableBuilder<bool>(
                                valueListenable: _isPaused,
                                builder: (context, isPau, _) {
                                  if (!isRec && !isPau) return const SizedBox.shrink();
                                  return Row(
                                    children: [
                                      const SizedBox(width: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: AppTheme.red.withOpacity(0.8),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: AppTheme.red),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.circle, color: Colors.white, size: 10),
                                            const SizedBox(width: 6),
                                            ValueListenableBuilder<String>(
                                              valueListenable: _timerText,
                                              builder: (ctx, time, _) => Text(
                                                'REC $time',
                                                style: GoogleFonts.jetBrainsMono(
                                                    color: Colors.white, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isPau) ...[
                                        const SizedBox(width: 12),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppTheme.amber.withOpacity(0.8),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: AppTheme.amber),
                                          ),
                                          child: Text(
                                            'PAUSED',
                                            style: GoogleFonts.jetBrainsMono(
                                                color: Colors.black, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    // home screen record
                    if( widget.showControls)
                    Positioned(
                      bottom: 30,
                      right: 30,
                      child: Row(
                        children: [
                          Transform.scale(
                            scale: 1.5,
                            child: _buildRecordingControls(() => setDialogState(() {})),
                          ),
                          const SizedBox(width: 40),
                          GestureDetector(
                            onTap: () => _takeSnapshot(updateDialog: () => setDialogState(() {})),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _isTakingSnap ? Colors.grey : AppTheme.cyan,
                                shape: BoxShape.circle,
                                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
                              ),
                              child: _isTakingSnap
                                  ? const SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                                    )
                                  : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 28),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    // Fullscreen closed: give the stream back to the small tile
    GlobalStreamCache.detach(widget.url, _exoFs);
    _exoFs.detach();
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    _chunkScannerTimer?.cancel();
    GlobalStreamCache.detach(widget.url, _exoSmall);
    GlobalStreamCache.detach(widget.url, _exoFs);
    _exoSmall.detach();
    _exoFs.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final hasUrl = widget.url.isNotEmpty;
    final h = MediaQuery.of(context).size.width >= 600 ? 250.0 : 200.0;

    return GestureDetector(
      onTap: hasUrl ? _showFloatingScreen : null,
      child: Container(
        height: h,
        decoration: BoxDecoration(
          color: AppTheme.bgRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderDim),
        ),
        child: Stack(
          children: [
            if (hasUrl)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ExoStreamView(controller: _exoSmall, cover: true),
                ),
              )
            else
              Center(child: Text('NO STREAM CONFIGURED', style: TextStyle(color: AppTheme.red))),

            Positioned(
              top: 10,
              left: 10,
              child: Row(
                children: [
                  StatusBadge(
                    label: hasUrl ? 'LIVE' : 'OFFLINE',
                    color: hasUrl ? AppTheme.green : AppTheme.red,
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _isRecording,
                    builder: (context, isRec, _) {
                      return ValueListenableBuilder<bool>(
                        valueListenable: _isPaused,
                        builder: (context, isPau, _) {
                          if (!isRec && !isPau) return const SizedBox.shrink();
                          return Row(
                            children: [
                              const SizedBox(width: 8),
                              ValueListenableBuilder<String>(
                                valueListenable: _timerText,
                                builder: (ctx, time, _) => StatusBadge(label: 'REC $time', color: AppTheme.red),
                              ),
                              if (isPau) ...[
                                const SizedBox(width: 8),
                                StatusBadge(label: 'PAUSED', color: AppTheme.amber),
                              ],
                            ],
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            // if (hasUrl)
            // home screen record
            if (hasUrl && widget.showControls)
              Positioned(
                top: 10,
                right: 10,
                child: Row(
                  children: [
                    _buildRecordingControls(() {}),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => _takeSnapshot(),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _isTakingSnap ? Colors.grey : AppTheme.cyan,
                          shape: BoxShape.circle,
                        ),
                        child: _isTakingSnap
                            ? const SizedBox(
                                width: 10,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                      ),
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



// import 'dart:async';
// import 'dart:io';
// import 'dart:typed_data';

// import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
// import 'package:ffmpeg_kit_flutter_new/ffmpeg_session.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:path_provider/path_provider.dart';

// import '../../../core/services/recording_service.dart';
// import '../../../ui/app_theme.dart';
// import '../../../ui/gcs_widgets.dart';
// import 'exo_stream_view.dart';

// class RecordSessionState {
//   FFmpegSession? session;
//   String url = '';
//   DateTime? chunkStartTime;
//   Duration accumulatedTime = Duration.zero;
//   bool isRecording = false;
//   bool isPaused = false;
//   String currentFilePath = '';
//   bool holdSave = false;
// }

// class GlobalRecordingManager {
//   static final Map<String, RecordSessionState> sessions = {};
//   static final Set<String> registeredFiles = {};

//   static bool isCameraRecording(String url) {
//     return sessions.values.any((s) => s.url == url && s.isRecording);
//   }

//   static Future<void> stopAll() async {
//     for (var s in sessions.values) {
//       if (s.session != null) {
//         await FFmpegKit.cancel(s.session!.getSessionId());
//       }
//     }
//     sessions.clear();
//   }
// }

// /// Per-camera stream state shared by the tile, fullscreen and PiP players.
// class _CameraStream {
//   /// What should be shown: camera RTSP url, local UDP relay, or '' (nothing,
//   /// e.g. while FFmpeg is taking over the camera connection).
//   String source = '';

//   /// Players that want to show this camera. Only the LAST one plays, because the
//   /// camera allows one RTSP client and the relay port allows one UDP reader.
//   final List<ExoStreamController> owners = [];
//   Timer? retry;

//   ExoStreamController? get active => owners.isEmpty ? null : owners.last;
// }

// /// Decides which native player shows each camera (tile, fullscreen or PiP)
// /// and what it shows (RTSP or the recording relay).
// class GlobalStreamCache {
//   static final Map<String, _CameraStream> _streams = {};

//   static _CameraStream _stream(String url) => _streams.putIfAbsent(url, () => _CameraStream());

//   /// Camera URLs that currently have at least one player on screen.
//   static List<String> get urls =>
//       _streams.entries.where((e) => e.value.owners.isNotEmpty).map((e) => e.key).toList();

//   static String? get activeStreamUrl {
//     final list = urls;
//     return list.isEmpty ? null : list.first;
//   }

//   static String sourceOf(String url) => _streams[url]?.source ?? '';

//   /// Register a player for a camera. onTop = take over the stream now
//   /// (fullscreen, PiP); onTop: false = wait until the others are closed (tile).
//   static void attach(String url, ExoStreamController c, {bool onTop = true}) {
//     if (url.isEmpty) return;
//     final s = _stream(url);
//     if (s.owners.contains(c)) return;
//     c.onError = (msg) => _onError(url, c, msg);

//     if (!onTop && s.owners.isNotEmpty) {
//       s.owners.insert(0, c);
//       return;
//     }
//     final prev = s.active;
//     s.owners.add(c);
//     if (prev != null) prev.stop();
//     _playActive(url, delayed: prev != null);
//   }

//   /// Unregister a player; if it was showing the stream, the next one takes over.
//   static void detach(String url, ExoStreamController c) {
//     final s = _streams[url];
//     if (s == null || !s.owners.contains(c)) return;
//     final wasActive = s.active == c;
//     s.owners.remove(c);
//     if (wasActive) {
//       s.retry?.cancel();
//       c.stop();
//       _playActive(url, delayed: true);
//     }
//   }

//   /// Change what a camera shows (RTSP, relay, or '' to release the camera).
//   static void setSource(String url, String src) {
//     if (url.isEmpty) return;
//     final s = _stream(url);
//     s.retry?.cancel();
//     s.source = src;
//     final a = s.active;
//     if (a == null) return;
//     if (src.isEmpty) {
//       a.stop();
//     } else {
//       a.play(src);
//     }
//   }
//   // home screen video
//   static void promote(String url, ExoStreamController c) {
//   final s = _streams[url];
//   if (s == null || !s.owners.contains(c) || s.active == c) return;
//   final prev = s.active;
//   s.owners.remove(c);
//   s.owners.add(c);
//   prev?.stop();
//   _playActive(url, delayed: true);
// }

//   static Future<Uint8List?> snapshot(String url) async => _streams[url]?.active?.snapshot();

//   static void _playActive(String url, {required bool delayed}) {
//     final s = _streams[url];
//     if (s == null) return;
//     // Short delay lets the previous player release the RTSP session / UDP port
//     Future.delayed(Duration(milliseconds: delayed ? 500 : 0), () {
//       final a = s.active;
//       if (a != null && s.source.isNotEmpty) a.play(s.source);
//     });
//   }

//   /// ExoPlayer only reports real failures (not decoder warnings), so a simple retry is safe.
//   static void _onError(String url, ExoStreamController c, String msg) {
//     debugPrint('Stream error [$url]: $msg');
//     final s = _streams[url];
//     if (s == null || s.active != c || s.source.isEmpty) return;
//     final failed = s.source;
//     s.retry?.cancel();
//     s.retry = Timer(const Duration(seconds: 2), () {
//       if (s.active == c && s.source == failed) c.play(failed);
//     });
//   }

//   static Future<void> releaseAll() async {
//     if (GlobalRecordingManager.sessions.values.any((s) => s.isRecording)) return;
//     _streams.removeWhere((_, s) => s.owners.isEmpty);
//     await FlutterForegroundTask.stopService();
//   }
// }

// class CameraView extends StatefulWidget {
//   final String url;
//   final String label;
//   final String taskName;
//   final int faceNumber;
//   final Function(String, DateTime, String, bool, String)? onSnapshot;
//   final Function(String, DateTime, String)? onVideoRecorded;
//   final bool visible;
//   // record btn
//   final bool showControls;
    
//   // final bool recordBtn;

//   const CameraView({
//     super.key,
//     required this.url,
//     required this.label,
//     required this.taskName,
//     this.faceNumber = 1,
//     this.onSnapshot,
//     this.onVideoRecorded,
//     // home screen video
//     this.visible = true,
//     // record btn
//     this.showControls = true,

//   });


//   @override
//   State<CameraView> createState() => _CameraViewState();
// }

// class _CameraViewState extends State<CameraView> with AutomaticKeepAliveClientMixin {
//   // Native players for the small tile and fullscreen. GlobalStreamCache decides
//   // which one (or the PiP window) is allowed to show the stream at any moment.
//   final ExoStreamController _exoSmall = ExoStreamController();
//   final ExoStreamController _exoFs = ExoStreamController();

//   final ValueNotifier<bool> _isRecording = ValueNotifier(false);
//   final ValueNotifier<bool> _isPaused = ValueNotifier(false);
//   final ValueNotifier<String> _timerText = ValueNotifier("00:00:00");

//   bool _isTakingSnap = false;

//   Timer? _uiTimer;
//   Timer? _chunkScannerTimer;

//   int get _relayPort => widget.label.endsWith('A') ? 6001 : 6002;
//   // FFmpeg side (sender)
//   String get _relayOutUrl => 'udp://127.0.0.1:$_relayPort?pkt_size=1316';
//   // ExoPlayer side (receiver) – plain URL, exactly like the Kotlin app
//   String get _relayUrl => 'udp://127.0.0.1:$_relayPort';

//   String get _basePrefix {
//     final safeTaskName = widget.taskName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
//     final safeCamLabel = widget.label.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
//     return '${safeTaskName}_Face_${widget.faceNumber}_${safeCamLabel}_vid';
//   }

//   RecordSessionState get session {
//     if (!GlobalRecordingManager.sessions.containsKey(widget.label)) {
//       GlobalRecordingManager.sessions[widget.label] = RecordSessionState();
//     }
//     return GlobalRecordingManager.sessions[widget.label]!;
//   }

//   @override
//   bool get wantKeepAlive => true;

//       // home screen video
//     @override
// void didUpdateWidget(covariant CameraView old) {
//   super.didUpdateWidget(old);
//   if (widget.visible && !old.visible && widget.url.isNotEmpty) {
//     GlobalStreamCache.promote(widget.url, _exoSmall);
//   }
// }


//   @override
//   void initState() {
//     super.initState();
//     _recoverRecordingState();
//     _startTimers();


//     if (widget.url.isNotEmpty) {
//       final s = session;
//       final recordingThisCam = s.isRecording && s.url == widget.url;
//       if (!recordingThisCam && GlobalStreamCache.sourceOf(widget.url).isEmpty) {
//         GlobalStreamCache.setSource(widget.url, widget.url);
//       }
//       // Bottom of the stack: if PiP/fullscreen already shows this camera, it keeps it.
//       GlobalStreamCache.attach(widget.url, _exoSmall, onTop: widget.visible);
      
//     }
//   }

//   /// Changes what this camera shows in whichever player is active (tile, fullscreen or PiP).
//   void _setSource(String src) => GlobalStreamCache.setSource(widget.url, src);

//   // ───────────────────────────── Timers / files ─────────────────────────────

//   void _startTimers() {
//     _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
//       if (!mounted) return;
//       final s = session;
//       if (s.isRecording) {
//         Duration d = s.accumulatedTime;
//         if (!s.isPaused && s.chunkStartTime != null) {
//           d += DateTime.now().difference(s.chunkStartTime!);
//         }
//         String h = d.inHours.toString().padLeft(2, '0');
//         String m = (d.inMinutes % 60).toString().padLeft(2, '0');
//         String sec = (d.inSeconds % 60).toString().padLeft(2, '0');
//         _timerText.value = "$h:$m:$sec";
//       }
//     });

//     _chunkScannerTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
//       if (session.isRecording) {
//         await _registerCompletedChunks();
//       }
//     });
//   }

//   void _recoverRecordingState() {
//     final s = session;
//     if ((s.isRecording || s.isPaused) && s.url == widget.url) {
//       _isRecording.value = s.isRecording;
//       _isPaused.value = s.isPaused;
//     }
//   }

//   Future<Directory> get _targetDir async {
//     Directory? baseDir;
//     if (Platform.isAndroid) {
//       baseDir = await getExternalStorageDirectory();
//     }
//     baseDir ??= await getApplicationDocumentsDirectory();

//     final dir = Directory('${baseDir.path}/VividGCS_Videos');
//     if (!await dir.exists()) {
//       await dir.create(recursive: true);
//     }
//     return dir;
//   }

//   Future<int> _getNextSequenceNumber(String dirPath) async {
//     final dir = Directory(dirPath);
//     int maxNum = -1;
//     if (await dir.exists()) {
//       final files = dir.listSync();
//       for (var file in files) {
//         final name = file.path.split(Platform.pathSeparator).last;
//         if (name.startsWith(_basePrefix) && name.endsWith('.ts')) {
//           final match = RegExp(r'_(\d{3})\.ts$').firstMatch(name);
//           if (match != null) {
//             final num = int.tryParse(match.group(1)!) ?? -1;
//             if (num > maxNum) maxNum = num;
//           }
//         }
//       }
//     }
//     return maxNum + 1;
//   }

//   Future<void> _registerCompletedChunks({bool force = false}) async {
//     if(!force && session.holdSave) return;
//     try {
//       final dir = await _targetDir;
//       if (!await dir.exists()) return;
//       final files = dir.listSync();

//       final currentActiveFile = session.currentFilePath;

//       List<File> matchedFiles = [];
//       for (var file in files) {
//         final name = file.path.split(Platform.pathSeparator).last;
//         if (name.contains(_basePrefix) && name.endsWith('.ts')) {
//           if (file.path != currentActiveFile) {
//             matchedFiles.add(File(file.path));
//           }
//         }
//       }

//       matchedFiles.sort((a, b) => a.path.compareTo(b.path));

//       for (var file in matchedFiles) {
//         if (!GlobalRecordingManager.registeredFiles.contains(file.path)) {
//           final length = await file.length();
//           if (length > 0) {
//             try {
//               widget.onVideoRecorded?.call(
//                 file.path,
//                 file.lastModifiedSync(),
//                 widget.label,
//               );
//               GlobalRecordingManager.registeredFiles.add(file.path);

//               if (mounted) {
//                 final mb = (length / (1024 * 1024)).toStringAsFixed(2);
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(content: Text('✅ SCANNER SAVED: $mb MB'), backgroundColor: Colors.green),
//                 );
//               }
//             } catch (e) {
//               if (mounted) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('❌ DB ERROR (Scanner): $e'),
//                     backgroundColor: Colors.red,
//                     duration: const Duration(seconds: 10),
//                   ),
//                 );
//               }
//             }
//           }
//         }
//       }
//     } catch (e) {
//       debugPrint("Scanner Error: $e");
//     }
//   }

//   // ─────────────────────────────── Recording ───────────────────────────────

//   Future<void> _startOrResumeRecording({VoidCallback? updateDialog}) async {
//     // record btn
//     // final bool showRecordBtn;
    
//     final s = session;
//     if (s.isRecording && !s.isPaused) return;

//     try {
//       if (Platform.isAndroid) {
//         if (await FlutterForegroundTask.checkNotificationPermission() != NotificationPermission.granted) {
//           await FlutterForegroundTask.requestNotificationPermission();
//         }
//         if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
//           await FlutterForegroundTask.requestIgnoreBatteryOptimization();
//         }
//       }

//       final dir = await _targetDir;
//       final startNum = await _getNextSequenceNumber(dir.path);

//       if (!await FlutterForegroundTask.isRunningService) {
//         await FlutterForegroundTask.startService(
//           notificationTitle: 'Vivid GCS Recording',
//           notificationText: 'Background stream active...',
//           callback: startCallback,
//         );
//       }

//       s.url = widget.url;
//       s.chunkStartTime = DateTime.now();
//       s.isRecording = true;
//       s.isPaused = false;
//       s.holdSave = true;
//       _isRecording.value = true;
//       _isPaused.value = false;

//       // Same sequence as the Kotlin app:
//       // 1. drop the direct RTSP view so FFmpeg is the only camera client
//       _setSource('');
//       await Future.delayed(const Duration(milliseconds: 100));

//       // 2. start FFmpeg (file + local UDP relay)
//       _spawnFFmpegProcess(s, startNum);

//       // 3. after 2.5 s, show the relay (also works if PiP is showing this camera)
//       // final relay = _relayUrl;
//       // Future.delayed(const Duration(milliseconds: 2500), () {
//       //   if (s.isRecording && !s.isPaused) _setSource(relay);
//       // });

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('${widget.label} Recording Started', style: GoogleFonts.jetBrainsMono(fontSize: 12)),
//             backgroundColor: AppTheme.green,
//           ),
//         );
//       }
//       updateDialog?.call();
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Failed: $e'), backgroundColor: AppTheme.red),
//         );
//       }
//     }
//   }

//   // void _spawnFFmpegProcess(RecordSessionState s, int currentStartNum) async {
//   //   if (!s.isRecording || s.isPaused) return;

//   //   final dir = await _targetDir;
//   //   final String currentFilePath =
//   //       '${dir.path}/${_basePrefix}_${currentStartNum.toString().padLeft(3, '0')}.ts';
//   //   s.currentFilePath = currentFilePath;

//   //   final List<String> arguments = [
//   //     '-y',
//   //     '-timeout', '10000000',
//   //     '-rtsp_transport', 'tcp',
//   //     // '-fflags', '+genpts+discardcorrupt',
//   //     '-fflags', '+genpts+discardcorrupt+nobuffer',
//   //     '-flags', 'low_delay',
//   //     '-probesize', '32768',
//   //     '-analyzeduration', '0',
//   //     '-i', widget.url,

//   //     // Output 1: local preview relay
//   //     '-map', '0:v', '-c:v', 'copy', '-an',
//   //     '-bsf:v', 'dump_extra',
//   //     '-f', 'mpegts',
//   //     '-mpegts_flags', '+resend_headers',
//   //     '-pat_period', '0.1',
//   //     '-flush_packets', '1',
//   //     '-muxdelay', '0',
//   //     '-muxpreload', '0',
//   //     _relayOutUrl,

//   //     // Output 2: file
//   //     '-map', '0:v', '-c:v', 'copy', '-an',
//   //     '-f', 'mpegts',
//   //     currentFilePath,
//   //   ];

//   //   final relayReady = Completer<void>();
//   //   try {
//   //     s.session = await FFmpegKit.executeWithArgumentsAsync(arguments, (finishedSession) async {
//   //       final returnCode = await finishedSession.getReturnCode();
//   //       if (returnCode != null && !returnCode.isValueSuccess() && !returnCode.isValueCancel()) {
//   //         final logs = await finishedSession.getLogsAsString();
//   //         debugPrint("FFMPEG LOG: $logs");
//   //         if (mounted) {
//   //           ScaffoldMessenger.of(context).showSnackBar(
//   //             SnackBar(
//   //               content: Text('CRASH: ${logs?.split('\n').last ?? "Error"}'),
//   //               backgroundColor: Colors.red,
//   //               duration: const Duration(seconds: 10),
//   //             ),
//   //           );
//   //         }
//   //       }

//   //       await Future.delayed(const Duration(seconds: 1));

//   //       final file = File(currentFilePath);
//   //       if (await file.exists()) {
//   //         final length = await file.length();
//   //         if (length > 0 && !s.holdSave && !GlobalRecordingManager.registeredFiles.contains(currentFilePath)) {
//   //           try {
//   //             widget.onVideoRecorded?.call(currentFilePath, DateTime.now(), widget.label);
//   //             GlobalRecordingManager.registeredFiles.add(currentFilePath);

//   //             if (mounted) {
//   //               final mb = (length / (1024 * 1024)).toStringAsFixed(2);
//   //               ScaffoldMessenger.of(context).showSnackBar(
//   //                 SnackBar(
//   //                   content: Text('✅ DB SAVED: $mb MB'),
//   //                   backgroundColor: Colors.green,
//   //                   duration: const Duration(seconds: 5),
//   //                 ),
//   //               );
//   //             }
//   //           } catch (e) {
//   //             if (mounted) {
//   //               ScaffoldMessenger.of(context).showSnackBar(
//   //                 SnackBar(
//   //                   content: Text('❌ DB ERROR: $e'),
//   //                   backgroundColor: Colors.red,
//   //                   duration: const Duration(seconds: 10),
//   //                 ),
//   //               );
//   //             }
//   //           }
//   //         }
//   //       }

//   //       // Auto-restart if the camera link dropped while still recording
//   //       if (s.isRecording && !s.isPaused) {
//   //         await Future.delayed(const Duration(seconds: 1));
//   //         final nextNum = await _getNextSequenceNumber(dir.path);
//   //         _spawnFFmpegProcess(s, nextNum);
//   //         // final relay = _relayUrl;
//   //         // Future.delayed(const Duration(milliseconds: 2500), () {
//   //         //   if (s.isRecording && !s.isPaused) _setSource(relay);
//   //         // });
//   //       }
//   //     },
//   //     null, // log callback
//   //   (stats) {
//   //     if ((stats.getSize() > 0 || stats.getVideoFrameNumber() > 0) &&
//   //         !relayReady.isCompleted) {
//   //       relayReady.complete();
//   //     }
//   //   },
//   // );

//   // // relayReady.future
//   // //     .timeout(const Duration(seconds: 6), onTimeout: () {})
//   // //     .then((_) {
//   // //   if (s.isRecording && !s.isPaused) _setSource(_relayUrl);
//   // // }
      
//   // //     );
//   // Future.delayed(const Duration(milliseconds: 300), () {
//   //       if (s.isRecording && !s.isPaused) _setSource(_relayUrl);
//   //     });
//   //   } catch (e) {
//   //     debugPrint("FATAL DART ERROR: $e");
//   //   }
//   // }

//   // 480p @ 15 fps
// static const int outH = 480;
// static int outFps = 15;
// static int keyInt = outFps; // keyframe every 1 second

// void _spawnFFmpegProcess(RecordSessionState s, int currentStartNum) async {
//   if (!s.isRecording || s.isPaused) return;

//   final dir = await _targetDir;
//   final String currentFilePath =
//       '${dir.path}/${_basePrefix}_${currentStartNum.toString().padLeft(3, '0')}.ts';
//   s.currentFilePath = currentFilePath;

//   final List<String> arguments = [
//     '-y',

//     // ---------- INPUT ----------
//     '-timeout', '10000000',
//     '-rtsp_transport', 'tcp',
//     // Give the decoder enough data to read SPS/PPS properly.
//     // (tiny probesize/analyzeduration is fine for -c copy, NOT for transcoding)
//     '-probesize', '1000000',
//     '-analyzeduration', '1000000',
//     // No discardcorrupt / nobuffer here: they cause broken reference frames
//     '-fflags', '+genpts',
//     // OPTIONAL hardware decode if software decode is too slow:
//     // '-c:v', 'h264_mediacodec',
//     '-i', widget.url,

//     // ---------- VIDEO FILTER ----------
//     '-map', '0:v:0',
//     '-an',
//     '-vf', 'scale=-2:$outH:flags=fast_bilinear,fps=$outFps,format=yuv420p',

//     // ---------- ENCODER ----------
//     '-c:v', 'libx264',
//     '-preset', 'ultrafast',
//     '-tune', 'zerolatency',
//     '-profile:v', 'baseline',
//     '-level', '3.1',
//     '-b:v', '800k',
//     '-maxrate', '850k',
//     '-bufsize', '1700k',
//     '-g', '$keyInt',
//     '-keyint_min', '$keyInt',
//     '-sc_threshold', '0',
//     '-bf', '0',
//     // SPS/PPS before every keyframe so the relay player can join anytime
//     '-x264-params', 'repeat-headers=1:scenecut=0',
//     '-fps_mode', 'cfr',

//     // ---------- OUTPUTS ----------
//     '-f', 'tee',
//     '[f=mpegts]$currentFilePath|'
//         '[f=mpegts:onfail=ignore:mpegts_flags=+resend_headers:pat_period=0.1:flush_packets=1]$_relayOutUrl',
//   ];
// // void _spawnFFmpegProcess(RecordSessionState s, int currentStartNum) async {
// //     if (!s.isRecording || s.isPaused) return;

// //     final dir = await _targetDir;
// //     final String currentFilePath =
// //         '${dir.path}/${_basePrefix}_${currentStartNum.toString().padLeft(3, '0')}.ts';
// //     s.currentFilePath = currentFilePath;

// //     // 1. Set FPS to 15
// //     const int w = 854;
// //     const int h = 480;
// //     const int fps = 15; 

// //     final List<String> arguments = [
// //       '-y',
// //       '-timeout', '10000000',
// //       '-rtsp_transport', 'tcp',
// //       '-fflags', '+genpts+discardcorrupt+nobuffer',
// //       '-flags', 'low_delay',
// //       '-probesize', '32768',
// //       '-analyzeduration', '0',
// //       '-i', widget.url,

// //       '-map', '0:v',
// //       '-an',
// //       '-vf', 'scale=$w:$h,fps=$fps',
// //       '-c:v', 'libx264',
      
// //       // 2. Improve compression efficiency without causing CPU lag
// //       '-preset', 'veryfast',   
// //       '-tune', 'zerolatency',
// //       '-profile:v', 'main',    
// //       '-pix_fmt', 'yuv420p',
      
// //       // 3. Throttle bitrate to hit ~400-450MB per hour
// //       '-b:v', '850k',          
// //       '-maxrate', '1000k',     
// //       '-bufsize', '2000k',     
      
// //       // 4. Update keyframe interval to match the new 15 FPS (1 keyframe per second)
// //       '-g', '15',              
// //       '-keyint_min', '15',
// //       '-bf', '0',

// //       '-f', 'tee',
// //       '[f=mpegts]$currentFilePath|'
// //           '[f=mpegts:mpegts_flags=+resend_headers:pat_period=0.1:flush_packets=1]$_relayOutUrl',
// //     ];
    

//   final relayReady = Completer<void>();
//   try {
//     s.session = await FFmpegKit.executeWithArgumentsAsync(
//       arguments,
//       (finishedSession) async {
//         final returnCode = await finishedSession.getReturnCode();
//         if (returnCode != null && !returnCode.isValueSuccess() && !returnCode.isValueCancel()) {
//           final logs = await finishedSession.getLogsAsString();
//           debugPrint("FFMPEG LOG: $logs");
//           if (mounted) {
//             ScaffoldMessenger.of(context).showSnackBar(
//               SnackBar(
//                 content: Text('CRASH: ${logs?.split('\n').last ?? "Error"}'),
//                 backgroundColor: Colors.red,
//                 duration: const Duration(seconds: 10),
//               ),
//             );
//           }
//         }

//         await Future.delayed(const Duration(seconds: 1));

//         final file = File(currentFilePath);
//         if (await file.exists()) {
//           final length = await file.length();
//           if (length > 0 &&
//               !s.holdSave &&
//               !GlobalRecordingManager.registeredFiles.contains(currentFilePath)) {
//             try {
//               widget.onVideoRecorded?.call(currentFilePath, DateTime.now(), widget.label);
//               GlobalRecordingManager.registeredFiles.add(currentFilePath);

//               if (mounted) {
//                 final mb = (length / (1024 * 1024)).toStringAsFixed(2);
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('✅ DB SAVED: $mb MB'),
//                     backgroundColor: Colors.green,
//                     duration: const Duration(seconds: 5),
//                   ),
//                 );
//               }
//             } catch (e) {
//               if (mounted) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('❌ DB ERROR: $e'),
//                     backgroundColor: Colors.red,
//                     duration: const Duration(seconds: 10),
//                   ),
//                 );
//               }
//             }
//           }
//         }

//         // Auto-restart if the camera link dropped while still recording
//         if (s.isRecording && !s.isPaused) {
//           await Future.delayed(const Duration(seconds: 1));
//           final nextNum = await _getNextSequenceNumber(dir.path);
//           _spawnFFmpegProcess(s, nextNum);
//         }
//       },
//       null, // log callback
//       (stats) {
//         // First encoded frames are out -> relay is about to carry video
//         if ((stats.getSize() > 0 || stats.getVideoFrameNumber() > 0) &&
//             !relayReady.isCompleted) {
//           relayReady.complete();
//         }
//       },
//     );

//     // Wait for real output (max 8 s), then give the first keyframe a moment
//     relayReady.future
//         .timeout(const Duration(seconds: 8), onTimeout: () {})
//         .then((_) async {
//       await Future.delayed(const Duration(milliseconds: 600));
//       if (s.isRecording && !s.isPaused) _setSource(_relayUrl);
//     });
//   } catch (e) {
//     debugPrint("FATAL DART ERROR: $e");
//   }
// }

// // If pause it is storing video as seperate file
// Future<void> _mergeSessionChunks() async {
//   final dir = await _targetDir;

//   final chunks = dir
//       .listSync()
//       .whereType<File>()
//       .where((f) {
//         final name = f.path.split(Platform.pathSeparator).last;
//         return name.contains(_basePrefix) &&
//             name.endsWith('.ts') &&
//             !GlobalRecordingManager.registeredFiles.contains(f.path);
//       })
//       .toList()
//     ..sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));

//   if (chunks.length < 2) return; // only one file, nothing to merge

//   final first = chunks.first;
//   final sink = first.openWrite(mode: FileMode.append);
//   for (final c in chunks.skip(1)) {
//     await sink.addStream(c.openRead());
//     await sink.flush();
//   }
//   await sink.close();

//   for (final c in chunks.skip(1)) {
//     await c.delete();
//   }
// }



//   Future<void> _pauseRecording({VoidCallback? updateDialog}) async {
//     final s = session;
//     s.isPaused = true;
//     _isPaused.value = true;

//     if (s.session != null) {
//       await FFmpegKit.cancel(s.session!.getSessionId());
//       s.session = null;
//     }
//     if (s.chunkStartTime != null) {
//       s.accumulatedTime += DateTime.now().difference(s.chunkStartTime!);
//     }

//     // FFmpeg has released the camera; go back to direct RTSP
//     await Future.delayed(const Duration(seconds: 1));
//     _setSource(widget.url);
//     updateDialog?.call();
//   }

//   Future<void> _discardUnsavedChunks() async {
//   try {
//     final dir = await _targetDir;
//     for (final f in dir.listSync()) {
//       final name = f.path.split(Platform.pathSeparator).last;
//       if (name.contains(_basePrefix) &&
//           name.endsWith('.ts') &&
//           !GlobalRecordingManager.registeredFiles.contains(f.path)) {
//         await File(f.path).delete();
//       }
//     }
//   } catch (e) {
//     debugPrint('Discard error: $e');
//   }
// }

//   Future<void> _stopEntirely({VoidCallback? updateDialog}) async {
//     try {
//       final s = session;
//       s.isRecording = false;
//       s.isPaused = false;
//       _isRecording.value = false;
//       _isPaused.value = false;
//       _timerText.value = "00:00:00";

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Stopping ${widget.label}...'),
//             backgroundColor: AppTheme.amber,
//             duration: const Duration(seconds: 2),
//           ),
//         );
//       }

//       if (s.session != null) {
//         await FFmpegKit.cancel(s.session!.getSessionId());
//         s.session = null;
//       }

//       await Future.delayed(const Duration(seconds: 1));
//       _setSource(widget.url);

//       await Future.delayed(const Duration(seconds: 1));
//       s.currentFilePath = '';
//       // pause it is storing video as separate file, so merge them into one file
//       // await _mergeSessionChunks();
//       await _registerCompletedChunks();

//       GlobalRecordingManager.sessions.remove(widget.label);

//       if (!GlobalRecordingManager.sessions.values.any((sess) => sess.isRecording)) {
//         await FlutterForegroundTask.stopService();
//       }

//             if (mounted) {
//         final save = await showDialog<bool>(
//           context: context,
//           barrierDismissible: false,
//           builder: (dialogContext) => AlertDialog(
//             backgroundColor: AppTheme.bgPanel,
//             title: Text('Recording Stopped', style: TextStyle(color: AppTheme.textHi)),
//             content: const Text(
//               'Save the recorded video to the database?',
//               style: TextStyle(color: Colors.white),
//             ),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.pop(dialogContext, true),
//                 child: Text('SAVE TO DB', style: TextStyle(color: AppTheme.cyan)),
//               ),
//               TextButton(
//                 onPressed: () => Navigator.pop(dialogContext, false),
//                 child: Text('CANCEL', style: TextStyle(color: AppTheme.textMid)),
//               ),
//             ],
//           ),
//         );

//         if (save == true) {
//           s.holdSave = false;
//           await _registerCompletedChunks(force: true);
//         } else {
//           await _discardUnsavedChunks();
//         }
//       }

//     } catch (e) {
//       debugPrint("Stop error: $e");
//     }
//     updateDialog?.call();
//   }

//   // ─────────────────────────────── Snapshot ───────────────────────────────

//   Future<void> _takeSnapshot({VoidCallback? updateDialog}) async {
//     if (_isTakingSnap || GlobalStreamCache.sourceOf(widget.url).isEmpty) return;
//     _isTakingSnap = true;
//     if (mounted) setState(() {});
//     updateDialog?.call();

//     try {
//       final bytes = await GlobalStreamCache.snapshot(widget.url);

//       _isTakingSnap = false;
//       if (mounted) setState(() {});
//       updateDialog?.call();

//       if (bytes == null) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: const Text('No video frame yet'), backgroundColor: AppTheme.amber),
//           );
//         }
//         return;
//       }

//       final dir = await _targetDir;
//       final timestamp = DateTime.now();
//       final filePath = '${dir.path}/snap_${timestamp.millisecondsSinceEpoch}.png';
//       await File(filePath).writeAsBytes(bytes);

//       if (mounted) {
//         bool isIssue = false;
//         final descCtrl = TextEditingController();
//         await showDialog(
//           context: context,
//           barrierDismissible: false,
//           builder: (ctx) => StatefulBuilder(
//             builder: (context, setModalState) => AlertDialog(
//               backgroundColor: AppTheme.bgPanel,
//               title: Text('Snapshot Captured', style: TextStyle(color: AppTheme.textHi)),
//               content: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   SwitchListTile(
//                     title: Text('Flag as Maintenance Issue?',
//                         style: TextStyle(color: AppTheme.textMid, fontSize: 12)),
//                     activeColor: AppTheme.red,
//                     value: isIssue,
//                     onChanged: (v) => setModalState(() => isIssue = v),
//                   ),
//                   if (isIssue)
//                     TextField(
//                       controller: descCtrl,
//                       style: TextStyle(color: AppTheme.textHi, fontSize: 12),
//                       decoration: InputDecoration(
//                         hintText: "Describe the damage/issue...",
//                         hintStyle: TextStyle(color: AppTheme.textLo),
//                       ),
//                     ),
//                 ],
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () {
//                     Navigator.pop(ctx);
//                     widget.onSnapshot?.call(filePath, timestamp, widget.label, isIssue, descCtrl.text);
//                   },
//                   child: Text('SAVE TO DB', style: TextStyle(color: AppTheme.cyan)),
//                 ),
//               ],
//             ),
//           ),
//         );
//       }
//     } catch (e) {
//       _isTakingSnap = false;
//       if (mounted) setState(() {});
//       updateDialog?.call();
//     }
//   }

//   // ─────────────────────────────── UI ───────────────────────────────

//   Widget _buildRecordingControls(VoidCallback updateState) {
//     return ValueListenableBuilder<bool>(
//       valueListenable: _isRecording,
//       builder: (context, isRec, _) {
//         return ValueListenableBuilder<bool>(
//           valueListenable: _isPaused,
//           builder: (context, isPau, _) {
//             return Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 if (!isRec && !isPau)
//                   GestureDetector(
//                     onTap: () => _startOrResumeRecording(updateDialog: updateState),
//                     child: Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
//                       child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 16),
//                     ),
//                   )
//                 else ...[
//                   GestureDetector(
//                     onTap: () => _stopEntirely(updateDialog: updateState),
//                     child: Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
//                       child: Icon(Icons.stop_rounded, color: AppTheme.red, size: 16),
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   GestureDetector(
//                     onTap: () {
//                       if (isRec && !isPau) {
//                         _pauseRecording(updateDialog: updateState);
//                       } else {
//                         _startOrResumeRecording(updateDialog: updateState);
//                       }
//                     },
//                     child: Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: isPau ? AppTheme.amber : Colors.white,
//                         shape: BoxShape.circle,
//                       ),
//                       child: Icon(
//                         isPau ? Icons.play_arrow_rounded : Icons.pause_rounded,
//                         color: Colors.black,
//                         size: 16,
//                       ),
//                     ),
//                   ),
//                 ],
//               ],
//             );
//           },
//         );
//       },
//     );
//   }

//   Future<void> _showFloatingScreen() async {
//     // Hand the stream over to the fullscreen player (camera/relay allow only one reader)
//     GlobalStreamCache.attach(widget.url, _exoFs);

//     await showGeneralDialog(
//       context: context,
//       barrierColor: Colors.black.withOpacity(0.95),
//       barrierDismissible: true,
//       barrierLabel: 'LiveFeed',
//       transitionDuration: const Duration(milliseconds: 250),
//       pageBuilder: (ctx, anim1, anim2) {
//         return SafeArea(
//           child: Scaffold(
//             backgroundColor: Colors.transparent,
//             body: StatefulBuilder(
//               builder: (context, setDialogState) {
//                 return Stack(
//                   children: [
//                     Center(
//                       child: AspectRatio(
//                         aspectRatio: 16 / 9,
//                         child: ExoStreamView(controller: _exoFs, cover: false),
//                       ),
//                     ),
//                     Positioned(
//                       top: 16,
//                       right: 16,
//                       child: IconButton(
//                         icon: const Icon(Icons.close_rounded, color: Colors.white, size: 36),
//                         onPressed: () => Navigator.pop(ctx),
//                       ),
//                     ),
//                     Positioned(
//                       top: 24,
//                       left: 24,
//                       child: Row(
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                             decoration: BoxDecoration(
//                               color: AppTheme.bgCard.withOpacity(0.8),
//                               borderRadius: BorderRadius.circular(6),
//                               border: Border.all(color: AppTheme.cyan),
//                             ),
//                             child: Text(
//                               '${widget.label} (LIVE)',
//                               style: GoogleFonts.jetBrainsMono(color: AppTheme.cyan, fontWeight: FontWeight.bold),
//                             ),
//                           ),
//                           ValueListenableBuilder<bool>(
//                             valueListenable: _isRecording,
//                             builder: (context, isRec, _) {
//                               return ValueListenableBuilder<bool>(
//                                 valueListenable: _isPaused,
//                                 builder: (context, isPau, _) {
//                                   if (!isRec && !isPau) return const SizedBox.shrink();
//                                   return Row(
//                                     children: [
//                                       const SizedBox(width: 12),
//                                       Container(
//                                         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                                         decoration: BoxDecoration(
//                                           color: AppTheme.red.withOpacity(0.8),
//                                           borderRadius: BorderRadius.circular(6),
//                                           border: Border.all(color: AppTheme.red),
//                                         ),
//                                         child: Row(
//                                           children: [
//                                             const Icon(Icons.circle, color: Colors.white, size: 10),
//                                             const SizedBox(width: 6),
//                                             ValueListenableBuilder<String>(
//                                               valueListenable: _timerText,
//                                               builder: (ctx, time, _) => Text(
//                                                 'REC $time',
//                                                 style: GoogleFonts.jetBrainsMono(
//                                                     color: Colors.white, fontWeight: FontWeight.bold),
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                       if (isPau) ...[
//                                         const SizedBox(width: 12),
//                                         Container(
//                                           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                                           decoration: BoxDecoration(
//                                             color: AppTheme.amber.withOpacity(0.8),
//                                             borderRadius: BorderRadius.circular(6),
//                                             border: Border.all(color: AppTheme.amber),
//                                           ),
//                                           child: Text(
//                                             'PAUSED',
//                                             style: GoogleFonts.jetBrainsMono(
//                                                 color: Colors.black, fontWeight: FontWeight.bold),
//                                           ),
//                                         ),
//                                       ],
//                                     ],
//                                   );
//                                 },
//                               );
//                             },
//                           ),
//                         ],
//                       ),
//                     ),
//                     // home screen record
//                     if( widget.showControls)
//                     Positioned(
//                       bottom: 30,
//                       right: 30,
//                       child: Row(
//                         children: [
//                           Transform.scale(
//                             scale: 1.5,
//                             child: _buildRecordingControls(() => setDialogState(() {})),
//                           ),
//                           const SizedBox(width: 40),
//                           GestureDetector(
//                             onTap: () => _takeSnapshot(updateDialog: () => setDialogState(() {})),
//                             child: Container(
//                               padding: const EdgeInsets.all(16),
//                               decoration: BoxDecoration(
//                                 color: _isTakingSnap ? Colors.grey : AppTheme.cyan,
//                                 shape: BoxShape.circle,
//                                 boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
//                               ),
//                               child: _isTakingSnap
//                                   ? const SizedBox(
//                                       width: 28,
//                                       height: 28,
//                                       child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
//                                     )
//                                   : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 28),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 );
//               },
//             ),
//           ),
//         );
//       },
//     );

//     // Fullscreen closed: give the stream back to the small tile
//     GlobalStreamCache.detach(widget.url, _exoFs);
//     _exoFs.detach();
//   }

//   @override
//   void dispose() {
//     _uiTimer?.cancel();
//     _chunkScannerTimer?.cancel();
//     GlobalStreamCache.detach(widget.url, _exoSmall);
//     GlobalStreamCache.detach(widget.url, _exoFs);
//     _exoSmall.detach();
//     _exoFs.detach();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     super.build(context);
//     final hasUrl = widget.url.isNotEmpty;
//     final h = MediaQuery.of(context).size.width >= 600 ? 250.0 : 200.0;

//     return GestureDetector(
//       onTap: hasUrl ? _showFloatingScreen : null,
//       child: Container(
//         height: h,
//         decoration: BoxDecoration(
//           color: AppTheme.bgRaised,
//           borderRadius: BorderRadius.circular(8),
//           border: Border.all(color: AppTheme.borderDim),
//         ),
//         child: Stack(
//           children: [
//             if (hasUrl)
//               Positioned.fill(
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(8),
//                   child: ExoStreamView(controller: _exoSmall, cover: true),
//                 ),
//               )
//             else
//               Center(child: Text('NO STREAM CONFIGURED', style: TextStyle(color: AppTheme.red))),

//             Positioned(
//               top: 10,
//               left: 10,
//               child: Row(
//                 children: [
//                   StatusBadge(
//                     label: hasUrl ? 'LIVE' : 'OFFLINE',
//                     color: hasUrl ? AppTheme.green : AppTheme.red,
//                   ),
//                   ValueListenableBuilder<bool>(
//                     valueListenable: _isRecording,
//                     builder: (context, isRec, _) {
//                       return ValueListenableBuilder<bool>(
//                         valueListenable: _isPaused,
//                         builder: (context, isPau, _) {
//                           if (!isRec && !isPau) return const SizedBox.shrink();
//                           return Row(
//                             children: [
//                               const SizedBox(width: 8),
//                               ValueListenableBuilder<String>(
//                                 valueListenable: _timerText,
//                                 builder: (ctx, time, _) => StatusBadge(label: 'REC $time', color: AppTheme.red),
//                               ),
//                               if (isPau) ...[
//                                 const SizedBox(width: 8),
//                                 StatusBadge(label: 'PAUSED', color: AppTheme.amber),
//                               ],
//                             ],
//                           );
//                         },
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ),
//             // if (hasUrl)
//             // home screen record
//             if (hasUrl && widget.showControls)
//               Positioned(
//                 top: 10,
//                 right: 10,
//                 child: Row(
//                   children: [
//                     _buildRecordingControls(() {}),
//                     const SizedBox(width: 10),
//                     GestureDetector(
//                       onTap: () => _takeSnapshot(),
//                       child: Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           color: _isTakingSnap ? Colors.grey : AppTheme.cyan,
//                           shape: BoxShape.circle,
//                         ),
//                         child: _isTakingSnap
//                             ? const SizedBox(
//                                 width: 10,
//                                 height: 18,
//                                 child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
//                               )
//                             : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }







// import 'dart:async';
// import 'dart:io';
// import 'dart:typed_data';

// import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
// import 'package:ffmpeg_kit_flutter_new/ffmpeg_session.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:path_provider/path_provider.dart';

// import '../../../core/services/recording_service.dart';
// import '../../../ui/app_theme.dart';
// import '../../../ui/gcs_widgets.dart';
// import 'exo_stream_view.dart';

// class RecordSessionState {
//   FFmpegSession? session;
//   String url = '';
//   DateTime? chunkStartTime;
//   Duration accumulatedTime = Duration.zero;
//   bool isRecording = false;
//   bool isPaused = false;
//   String currentFilePath = '';
// }

// class GlobalRecordingManager {
//   static final Map<String, RecordSessionState> sessions = {};
//   static final Set<String> registeredFiles = {};

//   static bool isCameraRecording(String url) {
//     return sessions.values.any((s) => s.url == url && s.isRecording);
//   }

//   static Future<void> stopAll() async {
//     for (var s in sessions.values) {
//       if (s.session != null) {
//         await FFmpegKit.cancel(s.session!.getSessionId());
//       }
//     }
//     sessions.clear();
//   }
// }

// /// Per-camera stream state shared by the tile, fullscreen and PiP players.
// class _CameraStream {
//   /// What should be shown: camera RTSP url, local UDP relay, or '' (nothing,
//   /// e.g. while FFmpeg is taking over the camera connection).
//   String source = '';

//   /// Players that want to show this camera. Only the LAST one plays, because the
//   /// camera allows one RTSP client and the relay port allows one UDP reader.
//   final List<ExoStreamController> owners = [];
//   Timer? retry;

//   ExoStreamController? get active => owners.isEmpty ? null : owners.last;
// }

// /// Decides which native player shows each camera (tile, fullscreen or PiP)
// /// and what it shows (RTSP or the recording relay).
// class GlobalStreamCache {
//   static final Map<String, _CameraStream> _streams = {};

//   static _CameraStream _stream(String url) => _streams.putIfAbsent(url, () => _CameraStream());

//   /// Camera URLs that currently have at least one player on screen.
//   static List<String> get urls =>
//       _streams.entries.where((e) => e.value.owners.isNotEmpty).map((e) => e.key).toList();

//   static String? get activeStreamUrl {
//     final list = urls;
//     return list.isEmpty ? null : list.first;
//   }

//   static String sourceOf(String url) => _streams[url]?.source ?? '';

//   /// Register a player for a camera. onTop = take over the stream now
//   /// (fullscreen, PiP); onTop: false = wait until the others are closed (tile).
//   static void attach(String url, ExoStreamController c, {bool onTop = true}) {
//     if (url.isEmpty) return;
//     final s = _stream(url);
//     if (s.owners.contains(c)) return;
//     c.onError = (msg) => _onError(url, c, msg);

//     if (!onTop && s.owners.isNotEmpty) {
//       s.owners.insert(0, c);
//       return;
//     }
//     final prev = s.active;
//     s.owners.add(c);
//     if (prev != null) prev.stop();
//     _playActive(url, delayed: prev != null);
//   }

//   /// Unregister a player; if it was showing the stream, the next one takes over.
//   static void detach(String url, ExoStreamController c) {
//     final s = _streams[url];
//     if (s == null || !s.owners.contains(c)) return;
//     final wasActive = s.active == c;
//     s.owners.remove(c);
//     if (wasActive) {
//       s.retry?.cancel();
//       c.stop();
//       _playActive(url, delayed: true);
//     }
//   }

//   /// Change what a camera shows (RTSP, relay, or '' to release the camera).
//   static void setSource(String url, String src) {
//     if (url.isEmpty) return;
//     final s = _stream(url);
//     s.retry?.cancel();
//     s.source = src;
//     final a = s.active;
//     if (a == null) return;
//     if (src.isEmpty) {
//       a.stop();
//     } else {
//       a.play(src);
//     }
//   }

//   static Future<Uint8List?> snapshot(String url) async => _streams[url]?.active?.snapshot();

//   static void _playActive(String url, {required bool delayed}) {
//     final s = _streams[url];
//     if (s == null) return;
//     // Short delay lets the previous player release the RTSP session / UDP port
//     Future.delayed(Duration(milliseconds: delayed ? 500 : 0), () {
//       final a = s.active;
//       if (a != null && s.source.isNotEmpty) a.play(s.source);
//     });
//   }

//   /// ExoPlayer only reports real failures (not decoder warnings), so a simple retry is safe.
//   static void _onError(String url, ExoStreamController c, String msg) {
//     debugPrint('Stream error [$url]: $msg');
//     final s = _streams[url];
//     if (s == null || s.active != c || s.source.isEmpty) return;
//     final failed = s.source;
//     s.retry?.cancel();
//     s.retry = Timer(const Duration(seconds: 2), () {
//       if (s.active == c && s.source == failed) c.play(failed);
//     });
//   }

//   static Future<void> releaseAll() async {
//     if (GlobalRecordingManager.sessions.values.any((s) => s.isRecording)) return;
//     _streams.removeWhere((_, s) => s.owners.isEmpty);
//     await FlutterForegroundTask.stopService();
//   }
// }

// class CameraView extends StatefulWidget {
//   final String url;
//   final String label;
//   final String taskName;
//   final int faceNumber;
//   final Function(String, DateTime, String, bool, String)? onSnapshot;
//   final Function(String, DateTime, String)? onVideoRecorded;

//   const CameraView({
//     super.key,
//     required this.url,
//     required this.label,
//     required this.taskName,
//     this.faceNumber = 1,
//     this.onSnapshot,
//     this.onVideoRecorded,

//   });


//   @override
//   State<CameraView> createState() => _CameraViewState();
// }

// class _CameraViewState extends State<CameraView> with AutomaticKeepAliveClientMixin {
//   // Native players for the small tile and fullscreen. GlobalStreamCache decides
//   // which one (or the PiP window) is allowed to show the stream at any moment.
//   final ExoStreamController _exoSmall = ExoStreamController();
//   final ExoStreamController _exoFs = ExoStreamController();

//   final ValueNotifier<bool> _isRecording = ValueNotifier(false);
//   final ValueNotifier<bool> _isPaused = ValueNotifier(false);
//   final ValueNotifier<String> _timerText = ValueNotifier("00:00:00");

//   bool _isTakingSnap = false;

//   Timer? _uiTimer;
//   Timer? _chunkScannerTimer;

//   int get _relayPort => widget.label.endsWith('A') ? 6001 : 6002;
//   // FFmpeg side (sender)
//   String get _relayOutUrl => 'udp://127.0.0.1:$_relayPort?pkt_size=1316';
//   // ExoPlayer side (receiver) – plain URL, exactly like the Kotlin app
//   String get _relayUrl => 'udp://127.0.0.1:$_relayPort';

//   String get _basePrefix {
//     final safeTaskName = widget.taskName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
//     final safeCamLabel = widget.label.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
//     return '${safeTaskName}_Face_${widget.faceNumber}_${safeCamLabel}_vid';
//   }

//   RecordSessionState get session {
//     if (!GlobalRecordingManager.sessions.containsKey(widget.label)) {
//       GlobalRecordingManager.sessions[widget.label] = RecordSessionState();
//     }
//     return GlobalRecordingManager.sessions[widget.label]!;
//   }

//   @override
//   bool get wantKeepAlive => true;


//   @override
//   void initState() {
//     super.initState();
//     _recoverRecordingState();
//     _startTimers();

//     if (widget.url.isNotEmpty) {
//       final s = session;
//       final recordingThisCam = s.isRecording && s.url == widget.url;
//       if (!recordingThisCam && GlobalStreamCache.sourceOf(widget.url).isEmpty) {
//         GlobalStreamCache.setSource(widget.url, widget.url);
//       }
//       // Bottom of the stack: if PiP/fullscreen already shows this camera, it keeps it.
//       GlobalStreamCache.attach(widget.url, _exoSmall, onTop: false);
      
//     }
//   }

//   /// Changes what this camera shows in whichever player is active (tile, fullscreen or PiP).
//   void _setSource(String src) => GlobalStreamCache.setSource(widget.url, src);

//   // ───────────────────────────── Timers / files ─────────────────────────────

//   void _startTimers() {
//     _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
//       if (!mounted) return;
//       final s = session;
//       if (s.isRecording) {
//         Duration d = s.accumulatedTime;
//         if (!s.isPaused && s.chunkStartTime != null) {
//           d += DateTime.now().difference(s.chunkStartTime!);
//         }
//         String h = d.inHours.toString().padLeft(2, '0');
//         String m = (d.inMinutes % 60).toString().padLeft(2, '0');
//         String sec = (d.inSeconds % 60).toString().padLeft(2, '0');
//         _timerText.value = "$h:$m:$sec";
//       }
//     });

//     _chunkScannerTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
//       if (session.isRecording) {
//         await _registerCompletedChunks();
//       }
//     });
//   }

//   void _recoverRecordingState() {
//     final s = session;
//     if ((s.isRecording || s.isPaused) && s.url == widget.url) {
//       _isRecording.value = s.isRecording;
//       _isPaused.value = s.isPaused;
//     }
//   }

//   Future<Directory> get _targetDir async {
//     Directory? baseDir;
//     if (Platform.isAndroid) {
//       baseDir = await getExternalStorageDirectory();
//     }
//     baseDir ??= await getApplicationDocumentsDirectory();

//     final dir = Directory('${baseDir.path}/VividGCS_Videos');
//     if (!await dir.exists()) {
//       await dir.create(recursive: true);
//     }
//     return dir;
//   }

//   Future<int> _getNextSequenceNumber(String dirPath) async {
//     final dir = Directory(dirPath);
//     int maxNum = -1;
//     if (await dir.exists()) {
//       final files = dir.listSync();
//       for (var file in files) {
//         final name = file.path.split(Platform.pathSeparator).last;
//         if (name.startsWith(_basePrefix) && name.endsWith('.ts')) {
//           final match = RegExp(r'_(\d{3})\.ts$').firstMatch(name);
//           if (match != null) {
//             final num = int.tryParse(match.group(1)!) ?? -1;
//             if (num > maxNum) maxNum = num;
//           }
//         }
//       }
//     }
//     return maxNum + 1;
//   }

//   Future<void> _registerCompletedChunks() async {
//     try {
//       final dir = await _targetDir;
//       if (!await dir.exists()) return;
//       final files = dir.listSync();

//       final currentActiveFile = session.currentFilePath;

//       List<File> matchedFiles = [];
//       for (var file in files) {
//         final name = file.path.split(Platform.pathSeparator).last;
//         if (name.contains(_basePrefix) && name.endsWith('.ts')) {
//           if (file.path != currentActiveFile) {
//             matchedFiles.add(File(file.path));
//           }
//         }
//       }

//       matchedFiles.sort((a, b) => a.path.compareTo(b.path));

//       for (var file in matchedFiles) {
//         if (!GlobalRecordingManager.registeredFiles.contains(file.path)) {
//           final length = await file.length();
//           if (length > 0) {
//             try {
//               widget.onVideoRecorded?.call(
//                 file.path,
//                 file.lastModifiedSync(),
//                 widget.label,
//               );
//               GlobalRecordingManager.registeredFiles.add(file.path);

//               if (mounted) {
//                 final mb = (length / (1024 * 1024)).toStringAsFixed(2);
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(content: Text('✅ SCANNER SAVED: $mb MB'), backgroundColor: Colors.green),
//                 );
//               }
//             } catch (e) {
//               if (mounted) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('❌ DB ERROR (Scanner): $e'),
//                     backgroundColor: Colors.red,
//                     duration: const Duration(seconds: 10),
//                   ),
//                 );
//               }
//             }
//           }
//         }
//       }
//     } catch (e) {
//       debugPrint("Scanner Error: $e");
//     }
//   }

//   // ─────────────────────────────── Recording ───────────────────────────────

//   Future<void> _startOrResumeRecording({VoidCallback? updateDialog}) async {
//     final s = session;
//     if (s.isRecording && !s.isPaused) return;

//     try {
//       if (Platform.isAndroid) {
//         if (await FlutterForegroundTask.checkNotificationPermission() != NotificationPermission.granted) {
//           await FlutterForegroundTask.requestNotificationPermission();
//         }
//         if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
//           await FlutterForegroundTask.requestIgnoreBatteryOptimization();
//         }
//       }

//       final dir = await _targetDir;
//       final startNum = await _getNextSequenceNumber(dir.path);

//       if (!await FlutterForegroundTask.isRunningService) {
//         await FlutterForegroundTask.startService(
//           notificationTitle: 'Vivid GCS Recording',
//           notificationText: 'Background stream active...',
//           callback: startCallback,
//         );
//       }

//       s.url = widget.url;
//       s.chunkStartTime = DateTime.now();
//       s.isRecording = true;
//       s.isPaused = false;
//       _isRecording.value = true;
//       _isPaused.value = false;

//       // Same sequence as the Kotlin app:
//       // 1. drop the direct RTSP view so FFmpeg is the only camera client
//       _setSource('');
//       await Future.delayed(const Duration(milliseconds: 300));

//       // 2. start FFmpeg (file + local UDP relay)
//       _spawnFFmpegProcess(s, startNum);

//       // 3. after 2.5 s, show the relay (also works if PiP is showing this camera)
//       final relay = _relayUrl;
//       Future.delayed(const Duration(milliseconds: 2500), () {
//         if (s.isRecording && !s.isPaused) _setSource(relay);
//       });

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('${widget.label} Recording Started', style: GoogleFonts.jetBrainsMono(fontSize: 12)),
//             backgroundColor: AppTheme.green,
//           ),
//         );
//       }
//       updateDialog?.call();
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Failed: $e'), backgroundColor: AppTheme.red),
//         );
//       }
//     }
//   }

//   void _spawnFFmpegProcess(RecordSessionState s, int currentStartNum) async {
//     if (!s.isRecording || s.isPaused) return;

//     final dir = await _targetDir;
//     final String currentFilePath =
//         '${dir.path}/${_basePrefix}_${currentStartNum.toString().padLeft(3, '0')}.ts';
//     s.currentFilePath = currentFilePath;

//     final List<String> arguments = [
//       '-y',
//       '-timeout', '10000000',
//       '-rtsp_transport', 'tcp',
//       '-fflags', '+genpts+discardcorrupt',
//       '-i', widget.url,

//       // Output 1: local preview relay
//       '-map', '0:v', '-c:v', 'copy', '-an',
//       '-bsf:v', 'dump_extra',
//       '-f', 'mpegts',
//       '-mpegts_flags', '+resend_headers',
//       '-pat_period', '0.5',
//       '-flush_packets', '1',
//       _relayOutUrl,

//       // Output 2: file
//       '-map', '0:v', '-c:v', 'copy', '-an',
//       '-f', 'mpegts',
//       currentFilePath,
//     ];

//     try {
//       s.session = await FFmpegKit.executeWithArgumentsAsync(arguments, (finishedSession) async {
//         final returnCode = await finishedSession.getReturnCode();
//         if (returnCode != null && !returnCode.isValueSuccess() && !returnCode.isValueCancel()) {
//           final logs = await finishedSession.getLogsAsString();
//           debugPrint("FFMPEG LOG: $logs");
//           if (mounted) {
//             ScaffoldMessenger.of(context).showSnackBar(
//               SnackBar(
//                 content: Text('CRASH: ${logs?.split('\n').last ?? "Error"}'),
//                 backgroundColor: Colors.red,
//                 duration: const Duration(seconds: 10),
//               ),
//             );
//           }
//         }

//         await Future.delayed(const Duration(seconds: 1));

//         final file = File(currentFilePath);
//         if (await file.exists()) {
//           final length = await file.length();
//           if (length > 0 && !GlobalRecordingManager.registeredFiles.contains(currentFilePath)) {
//             try {
//               widget.onVideoRecorded?.call(currentFilePath, DateTime.now(), widget.label);
//               GlobalRecordingManager.registeredFiles.add(currentFilePath);

//               if (mounted) {
//                 final mb = (length / (1024 * 1024)).toStringAsFixed(2);
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('✅ DB SAVED: $mb MB'),
//                     backgroundColor: Colors.green,
//                     duration: const Duration(seconds: 5),
//                   ),
//                 );
//               }
//             } catch (e) {
//               if (mounted) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text('❌ DB ERROR: $e'),
//                     backgroundColor: Colors.red,
//                     duration: const Duration(seconds: 10),
//                   ),
//                 );
//               }
//             }
//           }
//         }

//         // Auto-restart if the camera link dropped while still recording
//         if (s.isRecording && !s.isPaused) {
//           await Future.delayed(const Duration(seconds: 1));
//           final nextNum = await _getNextSequenceNumber(dir.path);
//           _spawnFFmpegProcess(s, nextNum);
//           final relay = _relayUrl;
//           Future.delayed(const Duration(milliseconds: 2500), () {
//             if (s.isRecording && !s.isPaused) _setSource(relay);
//           });
//         }
//       });
//     } catch (e) {
//       debugPrint("FATAL DART ERROR: $e");
//     }
//   }

//   Future<void> _pauseRecording({VoidCallback? updateDialog}) async {
//     final s = session;
//     s.isPaused = true;
//     _isPaused.value = true;

//     if (s.session != null) {
//       await FFmpegKit.cancel(s.session!.getSessionId());
//       s.session = null;
//     }
//     if (s.chunkStartTime != null) {
//       s.accumulatedTime += DateTime.now().difference(s.chunkStartTime!);
//     }

//     // FFmpeg has released the camera; go back to direct RTSP
//     await Future.delayed(const Duration(seconds: 1));
//     _setSource(widget.url);
//     updateDialog?.call();
//   }

//   Future<void> _stopEntirely({VoidCallback? updateDialog}) async {
//     try {
//       final s = session;
//       s.isRecording = false;
//       s.isPaused = false;
//       _isRecording.value = false;
//       _isPaused.value = false;
//       _timerText.value = "00:00:00";

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Stopping ${widget.label}...'),
//             backgroundColor: AppTheme.amber,
//             duration: const Duration(seconds: 2),
//           ),
//         );
//       }

//       if (s.session != null) {
//         await FFmpegKit.cancel(s.session!.getSessionId());
//         s.session = null;
//       }

//       await Future.delayed(const Duration(seconds: 1));
//       _setSource(widget.url);

//       await Future.delayed(const Duration(seconds: 1));
//       s.currentFilePath = '';
//       await _registerCompletedChunks();

//       GlobalRecordingManager.sessions.remove(widget.label);

//       if (!GlobalRecordingManager.sessions.values.any((sess) => sess.isRecording)) {
//         await FlutterForegroundTask.stopService();
//       }
//     } catch (e) {
//       debugPrint("Stop error: $e");
//     }
//     updateDialog?.call();
//   }

//   // ─────────────────────────────── Snapshot ───────────────────────────────

//   Future<void> _takeSnapshot({VoidCallback? updateDialog}) async {
//     if (_isTakingSnap || GlobalStreamCache.sourceOf(widget.url).isEmpty) return;
//     _isTakingSnap = true;
//     if (mounted) setState(() {});
//     updateDialog?.call();

//     try {
//       final bytes = await GlobalStreamCache.snapshot(widget.url);

//       _isTakingSnap = false;
//       if (mounted) setState(() {});
//       updateDialog?.call();

//       if (bytes == null) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: const Text('No video frame yet'), backgroundColor: AppTheme.amber),
//           );
//         }
//         return;
//       }

//       final dir = await _targetDir;
//       final timestamp = DateTime.now();
//       final filePath = '${dir.path}/snap_${timestamp.millisecondsSinceEpoch}.png';
//       await File(filePath).writeAsBytes(bytes);

//       if (mounted) {
//         bool isIssue = false;
//         final descCtrl = TextEditingController();
//         await showDialog(
//           context: context,
//           barrierDismissible: false,
//           builder: (ctx) => StatefulBuilder(
//             builder: (context, setModalState) => AlertDialog(
//               backgroundColor: AppTheme.bgPanel,
//               title: Text('Snapshot Captured', style: TextStyle(color: AppTheme.textHi)),
//               content: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   SwitchListTile(
//                     title: Text('Flag as Maintenance Issue?',
//                         style: TextStyle(color: AppTheme.textMid, fontSize: 12)),
//                     activeColor: AppTheme.red,
//                     value: isIssue,
//                     onChanged: (v) => setModalState(() => isIssue = v),
//                   ),
//                   if (isIssue)
//                     TextField(
//                       controller: descCtrl,
//                       style: TextStyle(color: AppTheme.textHi, fontSize: 12),
//                       decoration: InputDecoration(
//                         hintText: "Describe the damage/issue...",
//                         hintStyle: TextStyle(color: AppTheme.textLo),
//                       ),
//                     ),
//                 ],
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () {
//                     Navigator.pop(ctx);
//                     widget.onSnapshot?.call(filePath, timestamp, widget.label, isIssue, descCtrl.text);
//                   },
//                   child: Text('SAVE TO DB', style: TextStyle(color: AppTheme.cyan)),
//                 ),
//               ],
//             ),
//           ),
//         );
//       }
//     } catch (e) {
//       _isTakingSnap = false;
//       if (mounted) setState(() {});
//       updateDialog?.call();
//     }
//   }

//   // ─────────────────────────────── UI ───────────────────────────────

//   Widget _buildRecordingControls(VoidCallback updateState) {
//     return ValueListenableBuilder<bool>(
//       valueListenable: _isRecording,
//       builder: (context, isRec, _) {
//         return ValueListenableBuilder<bool>(
//           valueListenable: _isPaused,
//           builder: (context, isPau, _) {
//             return Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 if (!isRec && !isPau)
//                   GestureDetector(
//                     onTap: () => _startOrResumeRecording(updateDialog: updateState),
//                     child: Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
//                       child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 16),
//                     ),
//                   )
//                 else ...[
//                   GestureDetector(
//                     onTap: () => _stopEntirely(updateDialog: updateState),
//                     child: Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
//                       child: Icon(Icons.stop_rounded, color: AppTheme.red, size: 16),
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   GestureDetector(
//                     onTap: () {
//                       if (isRec && !isPau) {
//                         _pauseRecording(updateDialog: updateState);
//                       } else {
//                         _startOrResumeRecording(updateDialog: updateState);
//                       }
//                     },
//                     child: Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: isPau ? AppTheme.amber : Colors.white,
//                         shape: BoxShape.circle,
//                       ),
//                       child: Icon(
//                         isPau ? Icons.play_arrow_rounded : Icons.pause_rounded,
//                         color: Colors.black,
//                         size: 16,
//                       ),
//                     ),
//                   ),
//                 ],
//               ],
//             );
//           },
//         );
//       },
//     );
//   }

//   Future<void> _showFloatingScreen() async {
//     // Hand the stream over to the fullscreen player (camera/relay allow only one reader)
//     GlobalStreamCache.attach(widget.url, _exoFs);

//     await showGeneralDialog(
//       context: context,
//       barrierColor: Colors.black.withOpacity(0.95),
//       barrierDismissible: true,
//       barrierLabel: 'LiveFeed',
//       transitionDuration: const Duration(milliseconds: 250),
//       pageBuilder: (ctx, anim1, anim2) {
//         return SafeArea(
//           child: Scaffold(
//             backgroundColor: Colors.transparent,
//             body: StatefulBuilder(
//               builder: (context, setDialogState) {
//                 return Stack(
//                   children: [
//                     Center(
//                       child: AspectRatio(
//                         aspectRatio: 16 / 9,
//                         child: ExoStreamView(controller: _exoFs, cover: false),
//                       ),
//                     ),
//                     Positioned(
//                       top: 16,
//                       right: 16,
//                       child: IconButton(
//                         icon: const Icon(Icons.close_rounded, color: Colors.white, size: 36),
//                         onPressed: () => Navigator.pop(ctx),
//                       ),
//                     ),
//                     Positioned(
//                       top: 24,
//                       left: 24,
//                       child: Row(
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                             decoration: BoxDecoration(
//                               color: AppTheme.bgCard.withOpacity(0.8),
//                               borderRadius: BorderRadius.circular(6),
//                               border: Border.all(color: AppTheme.cyan),
//                             ),
//                             child: Text(
//                               '${widget.label} (LIVE)',
//                               style: GoogleFonts.jetBrainsMono(color: AppTheme.cyan, fontWeight: FontWeight.bold),
//                             ),
//                           ),
//                           ValueListenableBuilder<bool>(
//                             valueListenable: _isRecording,
//                             builder: (context, isRec, _) {
//                               return ValueListenableBuilder<bool>(
//                                 valueListenable: _isPaused,
//                                 builder: (context, isPau, _) {
//                                   if (!isRec && !isPau) return const SizedBox.shrink();
//                                   return Row(
//                                     children: [
//                                       const SizedBox(width: 12),
//                                       Container(
//                                         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                                         decoration: BoxDecoration(
//                                           color: AppTheme.red.withOpacity(0.8),
//                                           borderRadius: BorderRadius.circular(6),
//                                           border: Border.all(color: AppTheme.red),
//                                         ),
//                                         child: Row(
//                                           children: [
//                                             const Icon(Icons.circle, color: Colors.white, size: 10),
//                                             const SizedBox(width: 6),
//                                             ValueListenableBuilder<String>(
//                                               valueListenable: _timerText,
//                                               builder: (ctx, time, _) => Text(
//                                                 'REC $time',
//                                                 style: GoogleFonts.jetBrainsMono(
//                                                     color: Colors.white, fontWeight: FontWeight.bold),
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                       if (isPau) ...[
//                                         const SizedBox(width: 12),
//                                         Container(
//                                           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                                           decoration: BoxDecoration(
//                                             color: AppTheme.amber.withOpacity(0.8),
//                                             borderRadius: BorderRadius.circular(6),
//                                             border: Border.all(color: AppTheme.amber),
//                                           ),
//                                           child: Text(
//                                             'PAUSED',
//                                             style: GoogleFonts.jetBrainsMono(
//                                                 color: Colors.black, fontWeight: FontWeight.bold),
//                                           ),
//                                         ),
//                                       ],
//                                     ],
//                                   );
//                                 },
//                               );
//                             },
//                           ),
//                         ],
//                       ),
//                     ),
//                     Positioned(
//                       bottom: 30,
//                       right: 30,
//                       child: Row(
//                         children: [
//                           Transform.scale(
//                             scale: 1.5,
//                             child: _buildRecordingControls(() => setDialogState(() {})),
//                           ),
//                           const SizedBox(width: 40),
//                           GestureDetector(
//                             onTap: () => _takeSnapshot(updateDialog: () => setDialogState(() {})),
//                             child: Container(
//                               padding: const EdgeInsets.all(16),
//                               decoration: BoxDecoration(
//                                 color: _isTakingSnap ? Colors.grey : AppTheme.cyan,
//                                 shape: BoxShape.circle,
//                                 boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
//                               ),
//                               child: _isTakingSnap
//                                   ? const SizedBox(
//                                       width: 28,
//                                       height: 28,
//                                       child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
//                                     )
//                                   : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 28),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 );
//               },
//             ),
//           ),
//         );
//       },
//     );

//     // Fullscreen closed: give the stream back to the small tile
//     GlobalStreamCache.detach(widget.url, _exoFs);
//     _exoFs.detach();
//   }

//   @override
//   void dispose() {
//     _uiTimer?.cancel();
//     _chunkScannerTimer?.cancel();
//     GlobalStreamCache.detach(widget.url, _exoSmall);
//     GlobalStreamCache.detach(widget.url, _exoFs);
//     _exoSmall.detach();
//     _exoFs.detach();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     super.build(context);
//     final hasUrl = widget.url.isNotEmpty;
//     final h = MediaQuery.of(context).size.width >= 600 ? 250.0 : 200.0;

//     return GestureDetector(
//       onTap: hasUrl ? _showFloatingScreen : null,
//       child: Container(
//         height: h,
//         decoration: BoxDecoration(
//           color: AppTheme.bgRaised,
//           borderRadius: BorderRadius.circular(8),
//           border: Border.all(color: AppTheme.borderDim),
//         ),
//         child: Stack(
//           children: [
//             if (hasUrl)
//               Positioned.fill(
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(8),
//                   child: ExoStreamView(controller: _exoSmall, cover: true),
//                 ),
//               )
//             else
//               Center(child: Text('NO STREAM CONFIGURED', style: TextStyle(color: AppTheme.red))),

//             Positioned(
//               top: 10,
//               left: 10,
//               child: Row(
//                 children: [
//                   StatusBadge(
//                     label: hasUrl ? 'LIVE' : 'OFFLINE',
//                     color: hasUrl ? AppTheme.green : AppTheme.red,
//                   ),
//                   ValueListenableBuilder<bool>(
//                     valueListenable: _isRecording,
//                     builder: (context, isRec, _) {
//                       return ValueListenableBuilder<bool>(
//                         valueListenable: _isPaused,
//                         builder: (context, isPau, _) {
//                           if (!isRec && !isPau) return const SizedBox.shrink();
//                           return Row(
//                             children: [
//                               const SizedBox(width: 8),
//                               ValueListenableBuilder<String>(
//                                 valueListenable: _timerText,
//                                 builder: (ctx, time, _) => StatusBadge(label: 'REC $time', color: AppTheme.red),
//                               ),
//                               if (isPau) ...[
//                                 const SizedBox(width: 8),
//                                 StatusBadge(label: 'PAUSED', color: AppTheme.amber),
//                               ],
//                             ],
//                           );
//                         },
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ),
//             if (hasUrl)
//               Positioned(
//                 top: 10,
//                 right: 10,
//                 child: Row(
//                   children: [
//                     _buildRecordingControls(() {}),
//                     const SizedBox(width: 10),
//                     GestureDetector(
//                       onTap: () => _takeSnapshot(),
//                       child: Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           color: _isTakingSnap ? Colors.grey : AppTheme.cyan,
//                           shape: BoxShape.circle,
//                         ),
//                         child: _isTakingSnap
//                             ? const SizedBox(
//                                 width: 16,
//                                 height: 16,
//                                 child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
//                               )
//                             : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }













 

