import 'package:flutter/material.dart';
import '../widgets/grid_cell.dart';
import 'dart:typed_data';
import 'package:window_manager/window_manager.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import '../../grid_config.dart';
import 'dart:io';

class GridScreen extends StatefulWidget {
  final int rows;
  final int columns;
  const GridScreen({super.key, required this.rows, required this.columns});

  @override
  State<GridScreen> createState() => _GridScreenState();
}

class _GridScreenState extends State<GridScreen> {
  late List<Uint8List?> _cellImages;
  late List<String?> _cellImageTypes;
  late List<String?> _cellFilePaths;
  bool _isFullScreen = false;
  bool _showFullScreenButton = true;
  Timer? _hideButtonTimer;

  @override
  void initState() {
    super.initState();
    int cellCount = widget.rows * widget.columns;
    _cellImages = List.filled(cellCount, null);
    _cellImageTypes = List.filled(cellCount, null);
    _cellFilePaths = List.filled(cellCount, '');
  }

  void _onMouseMove(PointerEvent event) {
    if (!_showFullScreenButton) {
      setState(() {
        _showFullScreenButton = true;
      });
    }
    _hideButtonTimer?.cancel();
    _hideButtonTimer = Timer(const Duration(seconds: 1), () {
      setState(() {
        _showFullScreenButton = false;
      });
    });
  }

  @override
  void dispose() {
    _hideButtonTimer?.cancel();
    super.dispose();
  }

  Future<void> _toggleFullScreen() async {
    if (_isFullScreen) {
      await windowManager.setFullScreen(false);
    } else {
      await windowManager.setFullScreen(true);
    }
    setState(() {
      _isFullScreen = !_isFullScreen;
    });
  }

  Future<void> _saveGridConfig() async {
    final mode = '${widget.rows}x${widget.columns}';
    final config = GridConfig(
      mode: mode,
      cells: _cellFilePaths.map((e) => e ?? '').toList(),
    );
    String? outputPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Grid Config',
      fileName: 'grid_config.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (outputPath != null) {
      final file = File(outputPath);
      await file.writeAsString(config.toJsonString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Config saved to $outputPath')),
      );
    }
  }

  Future<void> _loadGridConfig() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Open Grid Config',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final jsonStr = await file.readAsString();
      final config = GridConfig.fromJsonString(jsonStr);
      if (config.mode != '${widget.rows}x${widget.columns}') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Config mode (${config.mode}) does not match current grid.')),
        );
        return;
      }
      List<String?> newFilePaths = List<String?>.from(config.cells);
      List<Uint8List?> newImages = List.filled(newFilePaths.length, null);
      List<String?> newTypes = List.filled(newFilePaths.length, null);
      for (int i = 0; i < newFilePaths.length; i++) {
        final path = newFilePaths[i];
        if (path != null && path.isNotEmpty) {
          final ext = path.toLowerCase();
          try {
            final file = File(path);
            if (await file.exists()) {
              final bytes = await file.readAsBytes();
              if (ext.endsWith('.png') || ext.endsWith('.jpg') || ext.endsWith('.jpeg') || ext.endsWith('.jfif')) {
                newImages[i] = bytes;
                newTypes[i] = 'image';
              } else if (ext.endsWith('.gif')) {
                newImages[i] = bytes;
                newTypes[i] = 'gif';
              } else if (ext.endsWith('.mp4')) {
                newImages[i] = bytes;
                newTypes[i] = 'video';
              }
            }
          } catch (e) {
            // ignore errors, leave cell empty
          }
        }
      }
      setState(() {
        _cellFilePaths = newFilePaths;
        _cellImages = newImages;
        _cellImageTypes = newTypes;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Config loaded.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar:
          _isFullScreen
              ? null
              : AppBar(
                  title: Text('Grid: ${widget.columns}x${widget.rows}'),
                  actions: [
                    IconButton(
                      icon: Icon(Icons.save),
                      tooltip: 'Save Grid Config',
                      onPressed: _saveGridConfig,
                    ),
                    IconButton(
                      icon: Icon(Icons.folder_open),
                      tooltip: 'Open Grid Config',
                      onPressed: _loadGridConfig,
                    ),
                    IconButton(
                      icon: Icon(_isFullScreen ? Icons.fullscreen_exit : Icons.fullscreen),
                      tooltip: _isFullScreen ? 'Exit Fullscreen (F11)' : 'Enter Fullscreen (F11)',
                      onPressed: _toggleFullScreen,
                    ),
                  ],
                ),
      body: Focus(
        autofocus: true,
        onKey: (node, event) {
          if (event is RawKeyDownEvent && event.logicalKey == LogicalKeyboardKey.f11) {
            _toggleFullScreen();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          onHover: _onMouseMove,
          child: Stack(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  return Column(
                    children: List.generate(widget.rows, (rowIdx) {
                      return Expanded(
                        child: Row(
                          children: List.generate(widget.columns, (colIdx) {
                            int index = rowIdx * widget.columns + colIdx;
                            return Expanded(
                              child: GridCell(
                                imageBytes: _cellImages[index],
                                imageType: _cellImageTypes[index],
                                videoBytes:
                                    _cellImageTypes[index] == 'video'
                                        ? _cellImages[index]
                                        : null,
                                onDragDone: (detail) async {
                                  if (detail.files.isNotEmpty) {
                                    final file = detail.files.first;
                                    final bytes = await file.readAsBytes();
                                    final ext = file.name.toLowerCase();
                                    setState(() {
                                      _cellFilePaths[index] = file.path ?? '';
                                    });
                                    if (ext.endsWith('.png') ||
                                        ext.endsWith('.jpg') ||
                                        ext.endsWith('.jfif') ||
                                        ext.endsWith('.jpeg') ||
                                        ext.endsWith('.gif')) {
                                      setState(() {
                                        _cellImages[index] = bytes;
                                        _cellImageTypes[index] =
                                            ext.endsWith('.gif')
                                                ? 'gif'
                                                : 'image';
                                      });
                                    } else if (ext.endsWith('.mp4')) {
                                      setState(() {
                                        _cellImages[index] = bytes;
                                        _cellImageTypes[index] = 'video';
                                      });
                                    }
                                  }
                                },
                              ),
                            );
                          }),
                        ),
                      );
                    }),
                  );
                },
              ),
              if (_showFullScreenButton)
                Positioned(
                  top: 16,
                  right: 16,
                  child: IconButton(
                    icon: Icon(
                      _isFullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
                      color: Colors.white,
                      size: 32,
                    ),
                    tooltip: _isFullScreen ? 'Exit Full Screen' : 'Full Screen',
                    onPressed: _toggleFullScreen,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
