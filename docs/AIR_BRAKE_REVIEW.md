# Air Brake Test review · 2026-12-26

The eight practice steps cover a tractor and trailer with full air brakes on both units. They combine the air system checks with separate tractor and trailer parking tests and a service stop. The scripts are practice examples. The candidate must demonstrate the checks, report observed readings and follow the applicable CDL manual and the vehicle manufacturer's procedures.

The warning and valve steps ask the driver to report actual gauge readings and check the applicable CDL manual and manufacturer specifications. The manuals reviewed give different activation criteria. Do not treat a single pressure value as universal. Illustrations show example controls and do not establish instrument readings.

## Publication

The latest version-guarded Firestore commit to the existing PreTripInseption document at 2026-12-27T04:38:46.329430Z changed the four translations and pronunciation guides of steps 3 and 4 in the first chapter. The original scene identifiers and remaining steps were preserved. The English pronunciation guide is approximate.

Readback matched the proposed document. Chapters 2 and 3 were unchanged. The legacy blank seventh row in chapter 3 is filled in the reader from the corresponding five bundled steps. Flutter decoded the server result and offline asset identically with 8, 3 and 49 steps.

The original document and verified snapshot remain in the ignored local .cdl-review/inspection-JhYtmc directory as doc.json and after.json. For rollback, first compare the current update time and body to after.json. Restore the original first chapter from doc.json with a currentDocument.updateTime precondition, then read back and verify. Reconcile any intervening edits before rollback. Keep the asset and server versions aligned.

## Optional recorded narration

English inspection lessons use bundled ElevenLabs recordings by default. All 60 steps use Alexander – Clear, Steady and Refined with Eleven Multilingual v2 at 0.95 speed. Set useRecordings to false on InspectionSpeechCubit for system speech only. Air Brake Test uses step1.mp3 through step8.mp3 in `assets/audio/pretripaudios/airbrake/`. Only include recordings licensed for commercial distribution. Rebuild the application after adding the tracks. The folders `incabinspaction/` and `pretripinspaction/` under `assets/audio/pretripaudios/` contain 3 and 49 English recordings respectively, numbered from step1.mp3 in each folder. No provider key or network connection is needed at playback.

Air Brake Test uses scene identifiers in `air_scripts.json`. The other chapters use the chapter ID and exact English text in `inspection_scripts.json` because the source has no step IDs. Five bundled steps at positions 7–11 fill the existing gap in the server document. The third In-Cab script retains the source’s closing line “Air brake test finished” pending a content review. Read PSI as individual letters. Update a transcript only when replacing the corresponding recording. A missing file, a mismatched transcript or a failed player falls back to the device voice. Other languages continue to use device speech until matching recordings are available.

Before distribution, listen to each full recording on both platforms. Verify the numbers and units, the warning and valve checks, and the absence of cut-off words. Check that stop, changing steps, switching language and leaving the lesson cancel playback.
