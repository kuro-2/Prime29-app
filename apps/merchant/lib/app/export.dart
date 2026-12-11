import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Saves [csv] as a file, or copies it where saving isn't possible.
Future<void> saveCsv(BuildContext context, String fileName, String csv) async {
  final messenger = ScaffoldMessenger.of(context);
  Object? saved;
  try {
    saved = await FilePicker.saveFile(
      fileName: fileName,
      mimeType: 'text/csv',
      bytes: Uint8List.fromList(utf8.encode(csv)),
    );
  } on Object {
    saved = null;
  }
  if (saved == null) {
    await Clipboard.setData(ClipboardData(text: csv));
    messenger.showSnackBar(
      SnackBar(content: Text('$fileName copied to the clipboard.')),
    );
  }
}

/// Small loading/error wrapper for AsyncValue lists in the back office.
Widget asyncBody<T>(
  BuildContext context,
  AsyncValue<T> value, {
  required Widget Function(T data) data,
  required VoidCallback onRetry,
}) => switch (value) {
  AsyncData(value: final v) => data(v),
  AsyncError(:final error) => Padding(
    padding: EdgeInsets.all(context.space.s5),
    child: EmptyState(
      title: "Couldn't load this",
      message: error is AppFailure
          ? error.message
          : 'Check your connection and try again.',
      icon: Prime29Icons.warning,
      actionLabel: 'Try again',
      onAction: onRetry,
    ),
  ),
  _ => const Center(child: CircularProgressIndicator.adaptive()),
};
