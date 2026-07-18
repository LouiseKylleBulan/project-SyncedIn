import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

class AddReviewerDialogResult {
  final String title;
  final PlatformFile file;
  final Uint8List fileBytes;

  AddReviewerDialogResult({
    required this.title,
    required this.file,
    required this.fileBytes,
  });
}

class AddReviewerDialog extends StatefulWidget {
  final String initialTitle;
  final bool isProcessingParent;

  const AddReviewerDialog({
    super.key,
    this.initialTitle = '',
    this.isProcessingParent = false,
  });

  @override
  State<AddReviewerDialog> createState() => _AddReviewerDialogState();
}

class _AddReviewerDialogState extends State<AddReviewerDialog> {
  late TextEditingController _titleController;
  PlatformFile? _pickedFile;
  Uint8List? _pickedFileBytes;
  bool _isPickingFile = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickFileForDialog() async {
    if (!mounted) return;
    setState(() {
      _isPickingFile = true;
    });
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'pptx', 'doc', 'ppt', 'txt'],
        withData: true,
      );
      if (result != null && result.files.single.bytes != null && mounted) {
        setState(() {
          _pickedFile = result.files.single;
          _pickedFileBytes = result.files.single.bytes;
          if (_titleController.text.trim().isEmpty) {
            String fileNameWithoutExt = p.basenameWithoutExtension(
              _pickedFile!.name,
            );
            _titleController.text = fileNameWithoutExt;
          }
        });
      }
    } catch (e) {
      print("Error picking file in dialog: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking file: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPickingFile = false;
        });
      }
    }
  }

  void _submit() {
    if (_titleController.text.trim().isNotEmpty &&
        _pickedFile != null &&
        _pickedFileBytes != null) {
      Navigator.of(context).pop(
        AddReviewerDialogResult(
          title: _titleController.text.trim(),
          file: _pickedFile!,
          fileBytes: _pickedFileBytes!,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    bool canInteract = !widget.isProcessingParent && !_isPickingFile;
    return AlertDialog(
      title: const Text('Add New Reviewer'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Reviewer Title *'),
              enabled: canInteract,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon:
                  _isPickingFile
                      ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      )
                      : const Icon(Icons.upload_file),
              label: Text(_pickedFile?.name ?? 'Select File *'),
              onPressed: canInteract ? _pickFileForDialog : null,
            ),
            if (_pickedFile != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Selected: ${_pickedFile!.name}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed:
              widget.isProcessingParent
                  ? null
                  : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed:
              (_titleController.text.trim().isEmpty ||
                      _pickedFileBytes == null ||
                      !canInteract)
                  ? null
                  : _submit,
          child:
              widget.isProcessingParent
                  ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Theme.of(context).colorScheme.onPrimary,
                      strokeWidth: 2,
                    ),
                  )
                  : const Text('Add Material'),
        ),
      ],
    );
  }
}
