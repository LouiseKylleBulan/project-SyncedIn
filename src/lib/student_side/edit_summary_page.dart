import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

class EditSummaryPage extends StatefulWidget {
  final String initialContent;
  final String unitTitle;

  const EditSummaryPage({
    super.key,
    required this.initialContent,
    required this.unitTitle,
  });

  @override
  State<EditSummaryPage> createState() => _EditSummaryPageState();
}

class _EditSummaryPageState extends State<EditSummaryPage> {
  QuillController? _controller;
  bool _isLoading = true;
  final Color _primaryGreen = Colors.green[700]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _initializeController(widget.initialContent);
  }

  void _initializeController(String content) {
    try {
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
    } catch (e) {
      _controller = QuillController.basic();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _saveChanges() {
    if (_controller == null) return;

    final plainText = _controller!.document.toPlainText().trim();

    if (plainText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Summary content cannot be empty."),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    final json = jsonEncode(_controller!.document.toDelta().toJson());
    Navigator.of(context).pop(json);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      appBar: AppBar(
        title: const Text(
          "Edit Summary",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.check_rounded),
            onPressed: _isLoading ? null : _saveChanges,
            tooltip: 'Save Changes',
          ),
        ],
      ),
      body:
          _isLoading
              ? Center(child: CircularProgressIndicator(color: _primaryGreen))
              : _controller == null
              ? const Center(child: Text("Error initializing editor."))
              : Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    decoration: BoxDecoration(
                      color: _primaryGreen,
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(30),
                        bottomRight: Radius.circular(30),
                      ),
                    ),
                    child: Text(
                      widget.unitTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    color: Colors.white,
                    child: QuillSimpleToolbar(
                      controller: _controller!,
                      config: const QuillSimpleToolbarConfig(
                        multiRowsDisplay: false,
                        showFontSize: false,
                        showFontFamily: false,
                        showSearchButton: false,
                        toolbarIconAlignment: WrapAlignment.start,
                        headerStyleType: HeaderStyleType.buttons,
                        buttonOptions: QuillSimpleToolbarButtonOptions(
                          base: QuillToolbarBaseButtonOptions(
                            iconTheme: QuillIconTheme(
                              iconButtonSelectedData: IconButtonData(
                                color: Colors.green,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: QuillEditor.basic(
                            controller: _controller!,
                            config: const QuillEditorConfig(
                              padding: EdgeInsets.all(20),
                              placeholder: 'Start typing your summary here...',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
    );
  }
}
