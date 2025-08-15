import 'package:flutter/material.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:video_player/video_player.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

// Overlay controls widget for video player
class _VideoControls extends StatefulWidget {
  final VideoPlayerController controller;
  final VoidCallback onPlayPause;
  final VoidCallback onMuteUnmute;
  final VoidCallback onFullscreenToggle;
  final bool isMuted;
  final bool isFullscreen;
  const _VideoControls({
    required this.controller,
    required this.onPlayPause,
    required this.onMuteUnmute,
    required this.onFullscreenToggle,
    required this.isMuted,
    required this.isFullscreen,
    Key? key,
  }) : super(key: key);

  @override
  State<_VideoControls> createState() => _VideoControlsState();
}

class _VideoControlsState extends State<_VideoControls> {
  double _sliderValue = 0.0;
  bool _seeking = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_update);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_update);
    super.dispose();
  }

  void _update() {
    if (!_seeking && mounted) {
      setState(() {
        _sliderValue =
            widget.controller.value.position.inMilliseconds.toDouble();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.controller.value.duration.inMilliseconds.toDouble();
    final isPlaying = widget.controller.value.isPlaying;
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Slider(
            min: 0.0,
            max: duration > 0 ? duration : 1.0,
            value: _sliderValue.clamp(0.0, duration > 0 ? duration : 1.0),
            onChanged: (v) {
              setState(() {
                _sliderValue = v;
                _seeking = true;
              });
            },
            onChangeEnd: (v) {
              widget.controller.seekTo(Duration(milliseconds: v.toInt()));
              setState(() {
                _seeking = false;
              });
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                ),
                onPressed: widget.onPlayPause,
              ),
              IconButton(
                icon: Icon(
                  widget.isMuted ? Icons.volume_off : Icons.volume_up,
                  color: Colors.white,
                ),
                onPressed: widget.onMuteUnmute,
              ),
              IconButton(
                icon: Icon(
                  widget.isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                  color: Colors.white,
                ),
                onPressed: widget.onFullscreenToggle,
              ),
              Text(
                _formatDuration(widget.controller.value.position) +
                    ' / ' +
                    _formatDuration(widget.controller.value.duration),
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return '${d.inHours > 0 ? '${twoDigits(d.inHours)}:' : ''}$minutes:$seconds';
  }
}

class GridCell extends StatefulWidget {
  final Uint8List? imageBytes;
  final String? imageType; // 'image', 'gif', or 'video'
  final Uint8List? videoBytes; // for .mp4
  final String? videoPath; // absolute file path for .mp4
  final Function(DropDoneDetails) onDragDone;

  const GridCell({
    super.key,
    required this.imageBytes,
    required this.imageType,
    required this.onDragDone,
    this.videoBytes,
    this.videoPath,
  });

  @override
  State<GridCell> createState() => _GridCellState();
}

class _GridCellState extends State<GridCell> {
  VideoPlayerController? _videoController;
  File? _videoFile;
  String? _tempVideoPath;
  bool _showControls = false;
  bool _isMuted = true;
  bool _isFullscreen = false;

  Future<void> _toggleFullscreen() async {
    _isFullscreen = !_isFullscreen;
    if (_isFullscreen) {
      await windowManager.setFullScreen(true);
      await windowManager.setTitleBarStyle(TitleBarStyle.hidden, windowButtonVisibility: false);
    } else {
      await windowManager.setFullScreen(false);
      await windowManager.setTitleBarStyle(TitleBarStyle.normal);
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  @override
  void didUpdateWidget(GridCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoPath != oldWidget.videoPath ||
        widget.videoBytes != oldWidget.videoBytes) {
      _disposeVideo();
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    if (widget.imageType == 'video') {
      if (widget.videoPath != null) {
        _videoController = VideoPlayerController.file(File(widget.videoPath!));
        _videoController!
            .initialize()
            .then((_) {
              if (_videoController!.value.isInitialized) {
                _videoController!.setLooping(true);
                _videoController!.setVolume(_isMuted ? 0.0 : 1.0);
                _videoController!.play();
                if (mounted) setState(() {});
              } else {
                print("video file load failed");
              }
            })
            .catchError((e) {
              print("controller.initialize() error occurs: $e");
            });
      } else if (widget.videoBytes != null) {
        final docsDir = await getApplicationDocumentsDirectory();
        final tempPath =
            '${docsDir.path}\\${DateTime.now().millisecondsSinceEpoch}.mp4';
        final file = await File(tempPath).writeAsBytes(widget.videoBytes!);
        _videoFile = file;
        _tempVideoPath = file.path;
        _videoController = VideoPlayerController.file(file);
        _videoController!
            .initialize()
            .then((_) {
              if (_videoController!.value.isInitialized) {
                _videoController!.setLooping(true);
                _videoController!.setVolume(_isMuted ? 0.0 : 1.0);
                _videoController!.play();
                if (mounted) setState(() {});
              } else {
                print("video file load failed");
              }
            })
            .catchError((e) {
              print("controller.initialize() error occurs: $e");
            });
      }
    }
  }

  void _disposeVideo() {
    _videoController?.dispose();
    if (_videoFile != null) {
      _videoFile!.delete().catchError((_) {});
      _videoFile = null;
    }
    if (_tempVideoPath != null) {
      File(_tempVideoPath!).delete().catchError((_) {});
      _tempVideoPath = null;
    }
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: DropTarget(
        onDragDone: widget.onDragDone,
        child: Container(
          decoration: BoxDecoration(
            color: widget.imageType == 'video' && _videoController != null && _videoController!.value.isInitialized
                ? Colors.transparent
                : (widget.imageBytes == null && widget.videoBytes == null)
                    ? Colors.grey[900]
                    : Colors.grey[800],
            border: Border.all(color: Colors.black26),
          ),
          child:
              widget.imageBytes != null && widget.imageType != 'video'
                  ? InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 8.0,
                      child: Image.memory(
                        widget.imageBytes!,
                        fit: BoxFit.contain,
                      ),
                    )
                  : widget.imageType == 'video' &&
                      _videoController != null &&
                      _videoController!.value.isInitialized
                  ? MouseRegion(
                    onEnter: (_) => setState(() => _showControls = true),
                    onExit: (_) => setState(() => _showControls = false),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        AspectRatio(
                          aspectRatio: _videoController!.value.aspectRatio,
                          child: Container(
                            color: Colors.transparent,
                            child: VideoPlayer(_videoController!),
                          ),
                        ),
                        AnimatedOpacity(
                          opacity: _showControls ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 300),
                          child: _VideoControls(
                            controller: _videoController!,
                            onPlayPause: () => setState(() {
                              _videoController!.value.isPlaying
                                  ? _videoController!.pause()
                                  : _videoController!.play();
                            }),
                            onMuteUnmute: () => setState(() {
                              _isMuted = !_isMuted;
                              _videoController!.setVolume(
                                _isMuted ? 0.0 : 0.25,
                              );
                            }),
                            onFullscreenToggle: _toggleFullscreen,
                            isMuted: _isMuted,
                            isFullscreen: _isFullscreen,
                          ),
                        ),
                      ],
                    ),
                  )
                  : const Center(
                    child: Text(
                      'Drop image/gif/mp4 here',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ),
        ),
      ),
    );
  }
}
