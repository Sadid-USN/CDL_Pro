import 'dart:convert';

import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:flutter/services.dart';

/// The recording transcript is frozen separately from the updatable catalog.
class InspectionRecordings {
  InspectionRecordings(this._scripts, this._assets, [this._lessons = const {}]);
  final Map<(int, String), String> _lessons;

  final Map<String, dynamic> _scripts;
  final Set<String> _assets;

  static Future<InspectionRecordings> load() async {
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    final scripts = await rootBundle.loadString(
      'assets/audio/air_scripts.json',
    );
    final lessons =
        jsonDecode(
              await rootBundle.loadString(
                'assets/audio/inspection_scripts.json',
              ),
            )
            as Map<String, dynamic>;
    return InspectionRecordings(
      jsonDecode(scripts),
      assets.listAssets().toSet(),
      {
        for (final chapter in lessons.entries)
          for (final entry in chapter.value as List)
            (int.parse(chapter.key), entry['text'] as String):
                entry['asset'] as String,
      },
    );
  }

  // The two checklist chapters have no step IDs. Match the exact transcript
  // within the chapter so a reordered list cannot play another step's audio.
  String? lookup(
    AirBrakeScene? scene,
    String language,
    String text, {
    int? chapterId,
  }) {
    if (scene == null) {
      if (language != 'en' || chapterId == null) return null;
      final asset = _lessons[(chapterId, text)];
      if (asset == null) return null;
      return _bundled(asset);
    }
    final entry = _scripts[scene.name]?[language];
    if (entry == null || entry['text'] != text) return null;
    return _bundled(entry['asset'] as String);
  }

  String? _bundled(String asset) {
    final path = 'assets/audio/$asset';
    return _assets.contains(path) ? path : null;
  }
}
