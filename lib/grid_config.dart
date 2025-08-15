import 'dart:convert';

/// Represents the grid configuration for saving/loading.
class GridConfig {
  final String mode; // e.g., '2x2', '3x1', etc.
  final List<String> cells; // file paths, empty string for empty cells

  GridConfig({required this.mode, required this.cells});

  factory GridConfig.fromJson(Map<String, dynamic> json) {
    return GridConfig(
      mode: json['mode'] as String,
      cells: List<String>.from(json['cells'] ?? []),
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode,
        'cells': cells,
      };

  String toJsonString() => jsonEncode(toJson());

  static GridConfig fromJsonString(String src) {
    return GridConfig.fromJson(jsonDecode(src));
  }
}
