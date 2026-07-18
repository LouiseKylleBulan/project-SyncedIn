import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

class QuillViewer extends StatefulWidget {
  final String jsonContent;

  const QuillViewer({super.key, required this.jsonContent});

  @override
  State<QuillViewer> createState() => _QuillViewerState();
}

class _QuillViewerState extends State<QuillViewer> {
  late QuillController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeController(widget.jsonContent);
  }

  @override
  void didUpdateWidget(QuillViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.jsonContent != oldWidget.jsonContent) {
      _controller.dispose();
      _initializeController(widget.jsonContent);
    }
  }

  void _initializeController(String content) {
    setState(() => _isLoading = true);
    Document document;
    try {
      final decoded = jsonDecode(content);
      document = Document.fromJson(decoded);
    } catch (e) {
      document = Document()..insert(0, content);
    }
    _controller = QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
    );
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    // THE FIX: Wrap the editor in an AbsorbPointer to prevent interaction.
    // This makes it a "viewer" by disabling taps, scrolling within the editor,
    // and text selection.
    return AbsorbPointer(
      child: QuillEditor.basic(
        controller: _controller,
        // The non-existent 'readOnly' parameter is now completely removed.
        config: const QuillEditorConfig(
          padding: EdgeInsets.zero,
          autoFocus: false,
          expands: false,
        ),
      ),
    );
  }
}
