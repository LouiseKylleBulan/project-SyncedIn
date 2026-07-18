// lib/note_editor_page.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

class NoteEditorPage extends StatefulWidget {
  final String pageTitle;
  final String placeholder;

  const NoteEditorPage({
    super.key,
    required this.pageTitle,
    this.placeholder = 'Start writing...',
  });

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final QuillController _controller = QuillController.basic();
  bool _isSaving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_controller.document.isEmpty()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot post an empty note.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final contentJson = jsonEncode(_controller.document.toDelta().toJson());

    // Pop the screen and return the content to the previous page
    Navigator.of(context).pop(contentJson);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pageTitle),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          _isSaving
              ? const Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              )
              : TextButton(
                onPressed: _post,
                child: const Text(
                  'POST',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
        ],
      ),
      body: Column(
        children: [
          QuillSimpleToolbar(
            controller: _controller,
            config: const QuillSimpleToolbarConfig(
              showFontFamily: false,
              showFontSize: false,
              showSubscript: false,
              showSuperscript: false,
              multiRowsDisplay: false,
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: QuillEditor.basic(
              controller: _controller,
              config: QuillEditorConfig(
                padding: const EdgeInsets.all(16),
                placeholder: widget.placeholder,
                autoFocus: true,
                expands: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
