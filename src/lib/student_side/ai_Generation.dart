import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:mime/mime.dart';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  // Ensure bindings are initialized before loading .env
  WidgetsFlutterBinding.ensureInitialized();
  // Load environment variables from .env file
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Study Helper AI', // Updated Title
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const ai_generation(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ai_generation extends StatefulWidget {
  const ai_generation({super.key});

  @override
  State<ai_generation> createState() => _ai_generationState();
}

class _ai_generationState extends State<ai_generation> {
  final TextEditingController _textInputController = TextEditingController();
  final TextEditingController _additionalPromptController =
      TextEditingController();

  Uint8List? _pickedFileBytes;
  String _extractedText = '';
  String _generatedContent = '';
  bool _isLoading = false;
  String _loadingMessage = "Processing...";
  String? _errorMessage;
  String _selectedFileName = '';

  // API Clients and Config
  GenerativeModel? _geminiModel;
  String? _cloudConvertApiKey;

  @override
  void initState() {
    super.initState();
    _loadConfigAndInitializeApis();
  }

  void _loadConfigAndInitializeApis() {
    final geminiApiKey = dotenv.env['GEMINI_API_KEY'];
    _cloudConvertApiKey = dotenv.env['CLOUDCONVERT_API_KEY'];

    if (geminiApiKey == null ||
        geminiApiKey.isEmpty ||
        geminiApiKey == 'YOUR_GEMINI_API_KEY_HERE') {
      _showError(
        "Configuration Error: GEMINI_API_KEY not set correctly in .env file.",
      );
    } else {
      try {
        _geminiModel = GenerativeModel(
          model: 'gemini-1.5-flash-latest',
          apiKey: geminiApiKey,
        );
        debugPrint("Gemini Model Initialized.");
      } catch (e) {
        _showError(
          "Failed to initialize Gemini model: $e. Check API key validity.",
        );
      }
    }

    if (_cloudConvertApiKey == null ||
        _cloudConvertApiKey!.isEmpty ||
        _cloudConvertApiKey == 'YOUR_CLOUDCONVERT_API_KEY_HERE') {
      debugPrint(
        "Warning: CLOUDCONVERT_API_KEY not set in .env file. DOCX/PPT/PPTX conversion will fail if attempted.",
      );
    } else {
      debugPrint("CloudConvert API Key loaded.");
    }
  }

  void _showError(String message) {
    debugPrint("Error: $message");
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _errorMessage = message;
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _textInputController.dispose();
    _additionalPromptController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() {
      _isLoading = true;
      _loadingMessage = "Picking file...";
      _errorMessage = null;
      _generatedContent = '';
      _extractedText = '';
      _pickedFileBytes = null;
      _selectedFileName = '';
      _textInputController.clear();
    });

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'pptx', 'ppt'],
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        PlatformFile file = result.files.single;
        _selectedFileName = file.name;
        _pickedFileBytes = file.bytes!;
        String? fileExtension = file.extension?.toLowerCase();
        int headerLength = min(256, _pickedFileBytes!.length);
        String? mimeType = lookupMimeType(
          file.name,
          headerBytes: _pickedFileBytes!.sublist(0, headerLength),
        );
        debugPrint(
          "Picked file: $_selectedFileName, Extension: $fileExtension, MIME: $mimeType",
        );

        if (fileExtension == 'pdf' && mimeType == 'application/pdf') {
          setState(() {
            _loadingMessage = "Extracting text from PDF...";
          });
          await _extractTextFromPdfBytes(_pickedFileBytes!);
        } else if ((fileExtension == 'docx' ||
                fileExtension == 'pptx' ||
                fileExtension == 'ppt') &&
            mimeType != null &&
            (mimeType ==
                    'application/vnd.openxmlformats-officedocument.wordprocessingml.document' || // DOCX
                mimeType ==
                    'application/vnd.openxmlformats-officedocument.presentationml.presentation' || // PPTX
                mimeType ==
                    'application/vnd.ms-powerpoint' // PPT
                    )) {
          setState(() {
            _loadingMessage = "Preparing file conversion...";
          });
          await _extractTextViaCloudConvert(
            _pickedFileBytes!,
            _selectedFileName,
          );
        } else {
          String errorMsg;
          if (mimeType == null) {
            errorMsg =
                "Could not determine file type for '$_selectedFileName'.";
          } else {
            errorMsg =
                "Unsupported file type: .$fileExtension / MIME: $mimeType. Please select PDF, DOCX, PPT, or PPTX.";
          }
          debugPrint("Unsupported file type detected: $errorMsg");
          throw Exception(errorMsg);
        }
      } else {
        setState(() {
          _isLoading = false;
          if (result == null) {
            debugPrint("File picking cancelled.");
          } else {
            _errorMessage = "Could not load file data (bytes were null).";
          }
        });
      }
    } catch (e) {
      debugPrint("File Picking/Processing Error: $e");
      setState(() {
        _errorMessage = "Error handling file: ${e.toString()}";
        _isLoading = false;
        _pickedFileBytes = null;
        _selectedFileName = '';
      });
    }
  }

  Future<void> _extractTextFromPdfBytes(Uint8List pdfBytes) async {
    if (mounted) setState(() => _errorMessage = null);
    try {
      final PdfDocument document = PdfDocument(inputBytes: pdfBytes);
      String text = PdfTextExtractor(document).extractText();
      document.dispose();
      final trimmedText = text.trim();
      if (mounted) {
        setState(() {
          _extractedText = trimmedText;
          _isLoading = false;
          if (trimmedText.isEmpty) {
            _errorMessage =
                "Could not extract text from PDF (empty, image-based, or protected?).";
          } else {
            debugPrint("PDF extraction successful.");
            _errorMessage = null;
          }
        });
      }
    } catch (e) {
      debugPrint("Syncfusion PDF Extraction Error: $e");
      if (mounted) {
        setState(() {
          _extractedText = '';
          _errorMessage = "Error extracting text from PDF: ${e.toString()}";
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _extractTextViaCloudConvert(
    Uint8List fileBytes,
    String fileName,
  ) async {
    if (mounted) setState(() => _errorMessage = null);

    final apiKey = _cloudConvertApiKey;

    if (apiKey == null ||
        apiKey.isEmpty ||
        apiKey == 'YOUR_CLOUDCONVERT_API_KEY_HERE') {
      if (mounted)
        setState(() {
          _errorMessage = "CloudConvert API Key not configured in .env.";
          _isLoading = false;
        });
      return;
    }

    final client = http.Client();
    String? jobId;

    try {
      if (mounted)
        setState(() {
          _loadingMessage = "1/4 Creating conversion job...";
        });
      final jobUrl = Uri.parse('https://api.cloudconvert.com/v2/jobs');
      final jobPayload = jsonEncode({
        "tasks": {
          "import-my-file": {"operation": "import/upload"},
          "convert-to-txt": {
            "operation": "convert",
            "input": ["import-my-file"],
            "output_format": "txt",
            // "engine": "office",
          },
          "export-result": {
            "operation": "export/url",
            "input": ["convert-to-txt"],
            "inline": false,
          },
        },
        "tag": "flutter_study_helper",
      });

      final jobResponse = await client.post(
        jobUrl,
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jobPayload,
      );
      debugPrint('CloudConvert Create Job Status: ${jobResponse.statusCode}');
      if (jobResponse.statusCode != 201)
        throw Exception(
          'Failed CloudConvert job creation (${jobResponse.statusCode}): ${jobResponse.body}',
        );

      final jobData = jsonDecode(jobResponse.body)['data'];
      jobId = jobData['id'];
      final uploadTask = jobData['tasks'].firstWhere(
        (task) => task['name'] == 'import-my-file',
        orElse: () => null,
      );
      if (jobId == null ||
          uploadTask == null ||
          uploadTask['result']?['form']?['url'] == null)
        throw Exception('Invalid job/upload URL from CloudConvert.');
      debugPrint("CloudConvert job created: $jobId");

      if (mounted)
        setState(() {
          _loadingMessage = "2/4 Uploading $fileName...";
        });
      final uploadUrl = Uri.parse(uploadTask['result']['form']['url']);
      final uploadRequest = http.MultipartRequest('POST', uploadUrl);
      uploadTask['result']['form']['parameters'].forEach((key, value) {
        uploadRequest.fields[key] = value.toString();
      });
      uploadRequest.files.add(
        http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
      );
      final uploadStreamedResponse = await client.send(uploadRequest);
      debugPrint(
        'CloudConvert Upload File Status: ${uploadStreamedResponse.statusCode}',
      );
      if (uploadStreamedResponse.statusCode >= 300) {
        final body = await uploadStreamedResponse.stream.bytesToString();
        throw Exception(
          'Failed CloudConvert upload (${uploadStreamedResponse.statusCode}): $body',
        );
      }
      debugPrint('File uploaded.');

      if (mounted)
        setState(() {
          _loadingMessage = "3/4 Converting file...";
        });
      final jobStatusUrl = Uri.parse(
        'https://api.cloudconvert.com/v2/jobs/$jobId/wait',
      );
      debugPrint('Waiting for job $jobId...');
      final waitResponse = await client.get(
        jobStatusUrl,
        headers: {'Authorization': 'Bearer $apiKey'},
      );
      debugPrint('CloudConvert Wait Job Status: ${waitResponse.statusCode}');
      if (waitResponse.statusCode != 200)
        throw Exception(
          'Failed waiting for CloudConvert job (${waitResponse.statusCode}): ${waitResponse.body}',
        );
      final finishedJobData = jsonDecode(waitResponse.body)['data'];
      if (finishedJobData['status'] != 'finished') {
        final failedTask = finishedJobData['tasks'].firstWhere(
          (t) => t['status'] == 'error',
          orElse: () => null,
        );
        if (failedTask != null) {
          throw Exception(
            'CloudConvert task "${failedTask['name']}" failed: ${failedTask['message']}',
          );
        } else {
          throw Exception(
            'CloudConvert job failed. Status: ${finishedJobData['status']}',
          );
        }
      }

      final exportTaskResult = finishedJobData['tasks'].firstWhere(
        (task) =>
            task['name'] == 'export-result' && task['status'] == 'finished',
        orElse: () => null,
      );
      final downloadUrlString =
          exportTaskResult?['result']?['files']?[0]?['url'];
      if (downloadUrlString == null)
        throw Exception('Could not get download URL from CloudConvert.');
      debugPrint('Conversion successful.');

      if (mounted)
        setState(() {
          _loadingMessage = "4/4 Downloading text...";
        });
      final textResponse = await client.get(Uri.parse(downloadUrlString));
      debugPrint(
        'CloudConvert Download Text Status: ${textResponse.statusCode}',
      );
      if (textResponse.statusCode != 200)
        throw Exception(
          'Failed to download converted text (${textResponse.statusCode})',
        );

      final extracted = utf8.decode(textResponse.bodyBytes).trim();
      if (mounted) {
        setState(() {
          _extractedText = extracted;
          _isLoading = false;
          if (extracted.isEmpty) {
            _errorMessage = "File converted, but no text content found.";
          } else {
            debugPrint("CloudConvert extraction successful.");
            _errorMessage = null;
          }
        });
      }
    } catch (e) {
      debugPrint("CloudConvert Error: $e");
      if (jobId != null) {
        _deleteCloudConvertJob(jobId, apiKey, client);
      }
      if (mounted) {
        setState(() {
          _extractedText = '';
          _errorMessage = "CloudConvert Error: ${e.toString()}";
          _isLoading = false;
        });
      }
    } finally {
      client.close();
      debugPrint("CloudConvert HTTP client closed.");
    }
  }

  Future<void> _deleteCloudConvertJob(
    String jobId,
    String apiKey,
    http.Client client,
  ) async {
    try {
      debugPrint("Attempting delete job $jobId");
      await http.delete(
        Uri.parse('https://api.cloudconvert.com/v2/jobs/$jobId'),
        headers: {'Authorization': 'Bearer $apiKey'},
      );
      debugPrint("Delete req sent $jobId.");
    } catch (e) {
      debugPrint("Failed delete req $jobId: $e");
    }
  }

  Future<void> _generateContent(bool generateQuiz) async {
    if (_geminiModel == null) {
      _loadConfigAndInitializeApis(); // Attempt re-load
      if (_geminiModel == null) {
        _showError(_errorMessage ?? "Gemini model not initialized...");
        return;
      }
    }
    final String sourceText =
        _extractedText.isNotEmpty
            ? _extractedText
            : _textInputController.text.trim();
    if (sourceText.isEmpty) {
      setState(() {
        _errorMessage = "Please enter text or upload a file...";
      });
      return;
    }
    final String additionalInstructions =
        _additionalPromptController.text.trim();
    setState(() {
      _isLoading = true;
      _loadingMessage = "Generating content with Gemini...";
      _errorMessage = null;
      _generatedContent = '';
    });
    try {
      String prompt;
      String instructionSegment =
          additionalInstructions.isNotEmpty
              ? '...\n$additionalInstructions\n...\n\n'
              : '';
      if (generateQuiz) {
        prompt = """ 
            You are a helpful study assistant specializing in assessment creation. Your task is to transform the following text into an effective **Quiz**.

            Instructions for creating the quiz:
            1.  Identify Key Assessable Information: Extract the most important information suitable for testing recall and understanding. Focus strongly on:
                *   Key Concepts and Main Ideas that can be turned into questions.
                *   Essential Definitions (ideal for "What is..." or matching questions).
                *   Critical Facts, Dates, Names, Formulas, or Specific Data Points (good for multiple-choice or fill-in-the-blank).
                *   Main Arguments or Conclusions (can be tested with True/False or "Which statement best summarizes..." questions).
                *   **Cause/Effect relationships or sequences (suitable for ordering or "Why did..." questions).
            2.  Generate Varied Question Types: Create questions that test different aspects of knowledge. Aim for a mix, prioritizing:
                *   Multiple Choice Questions (: Include one clearly correct answer and 2-4 plausible but incorrect distractors based on the text.
                *   True/False Statements: Formulate clear statements that are definitively true or false according to the provided text.
                *   (Optional, if appropriate for text) Fill-in-the-Blank: Identify sentences where a key term/fact can be omitted for recall.
            3.  Structure for Assessment: Organize the quiz clearly.
                *   Number each question sequentially (Q1, Q2, etc.).
                *   For MCQs, label options clearly (A, B, C, D).
                *   Keep questions concise and unambiguous.
                *   Crucially: Provide the Correct Answer immediately after each question or its options. Clearly label it (e.g., "Answer: B", "Answer: True", "Answer: [Term]").
            4.  Format for Clarity:
                *   Use clear and direct language in questions and options.
                *   Ensure questions are directly answerable from the provided text content ONLY. Do not introduce outside information.
                *   Bold the Correct Answer label and the answer itself for easy identification.
            5.  Purpose: The quiz should accurately assess a user's understanding and retention of the core material presented in the text. Focus on the most significant learning points.
            $instructionSegment 
            Source Text: \"\"\"
            $sourceText \"\"\" Quiz: """;
      } else {
        prompt = """"
            You are a helpful study assistant. Your task is to transform the following text into effective Study Notes.

            Instructions for creating the notes:
            1.  Identify Core Content: Extract the most important information relevant for learning and recall. Focus strongly on:
                *   Key Concepts and Main Ideas
                *   Essential Definitions (state them clearly)
                *   Critical Facts, Dates, Names, Formulas, or Specific Data Points
                *   Main Arguments or Conclusions
                *   Cause/Effect relationships or sequences if important.
            2.  Structure for Study: Organize the notes logically for easy review. Strongly preferred structure:
                *   Use clear Headings or subheadings for major topics.
                *   Use bullet points or numbered lists for details under headings.
                *   Keep points concise.
            3.  Format for Clarity & Recall:
                *   Use clear and direct language.
                *   Bold key terms, definitions, or critical names/dates.
                *   Avoid long, dense paragraphs. Break down information.
                *   Ensure the output is formatted purely as notes, not conversational text.
            4.  Purpose: The notes should be optimized for someone studying this material, aiming for quick understanding and memorization for tests or review.
            $instructionSegment 
            Source Text:
            \"\"\"
            $sourceText
            \"\"\"

            **Study Notes:**
            """; // Note the final line indicating the start of the notes
      }
      debugPrint(
        "--- Sending Prompt to Gemini (${generateQuiz ? 'Quiz' : 'Summary'}) ---",
      );
      final content = [Content.text(prompt)];
      final responseStream = _geminiModel!.generateContentStream(content);
      StringBuffer buffer = StringBuffer();
      await for (var chunk in responseStream) {
        buffer.write(chunk.text);
      }
      final fullResponseText = buffer.toString();
      if (fullResponseText.isNotEmpty) {
        if (mounted) {
          setState(() {
            _generatedContent = fullResponseText;
            _isLoading = false;
          });
          debugPrint("Gemini generation successful.");
        }
      } else {
        throw Exception("Gemini failed...");
      }
    } catch (e) {
      debugPrint("Gemini API Error: $e");
      if (mounted) {
        setState(() {
          _errorMessage = "Error generating content: ${e.toString()}";
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool canGenerate =
        !_isLoading &&
        (_textInputController.text.trim().isNotEmpty ||
            _extractedText.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Helper AI'),
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (_errorMessage != null &&
                (_errorMessage!.contains("API Key") ||
                    _errorMessage!.contains("Configuration Error") ||
                    _errorMessage!.contains(".env")))
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Text(
                    '$_errorMessage',
                    style: TextStyle(
                      color: Colors.red.shade900,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

            const Text(
              '1. Enter Topic Text Manually:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _textInputController,
              maxLines: 5,
              minLines: 3,
              enabled: !_isLoading,
              decoration: InputDecoration(
                hintText: 'Paste or type your topic content here...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: "Clear manual text",
                  icon: const Icon(Icons.clear),
                  onPressed:
                      _isLoading
                          ? null
                          : () => setState(() {
                            _textInputController.clear();
                            if (_extractedText.isEmpty) {
                              _generatedContent = '';
                              _errorMessage = null;
                            }
                          }),
                ),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              '2. Or Upload File (PDF, DOCX, PPTX, PPT):',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_file),
              label: Text(
                _selectedFileName.isNotEmpty
                    ? 'File: $_selectedFileName'
                    : 'Select File',
              ),
              onPressed: _isLoading ? null : _pickFile,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 40),
              ),
            ),

            if (_selectedFileName.isNotEmpty &&
                _extractedText.isEmpty &&
                _isLoading &&
                _errorMessage == null)
              Padding(
                padding: const EdgeInsets.only(top: 10.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    SizedBox(width: 10),
                    Text(
                      _loadingMessage,
                      style: TextStyle(
                        color: Colors.blueGrey.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            if (_selectedFileName.isNotEmpty &&
                _extractedText.isNotEmpty &&
                !_isLoading)
              Padding(
                padding: const EdgeInsets.only(top: 10.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade600,
                      size: 20,
                    ),
                    SizedBox(width: 6),
                    Text(
                      "Text extracted successfully.",
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            if (_selectedFileName.isNotEmpty &&
                !_isLoading &&
                _errorMessage != null &&
                !_errorMessage!.contains("Configuration Error"))
              Padding(
                padding: const EdgeInsets.only(top: 10.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: Colors.red.shade600,
                      size: 20,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "Processing failed.",
                        style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            const Padding(
              padding: EdgeInsets.only(top: 6.0, bottom: 8.0),
              child: Text(
                "(DOCX, PPTX, PPT converted using CloudConvert)",
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),

            const Text(
              '3. Add Instructions (Optional):',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _additionalPromptController,
              maxLines: 4,
              minLines: 2,
              enabled: !_isLoading,
              decoration: InputDecoration(
                hintText: 'e.g., "Focus on definitions"...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: "Clear instructions",
                  icon: const Icon(Icons.clear),
                  onPressed:
                      _isLoading
                          ? null
                          : () => _additionalPromptController.clear(),
                ),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              '4. Generate:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.summarize),
                    label: const Text('Summary'),
                    onPressed:
                        canGenerate ? () => _generateContent(false) : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.quiz),
                    label: const Text('Quiz'),
                    onPressed:
                        canGenerate ? () => _generateContent(true) : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (_isLoading && _loadingMessage.contains("Gemini"))
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text(_loadingMessage),
                    ],
                  ),
                ),
              ),

            if (_errorMessage != null &&
                !_errorMessage!.contains("Configuration Error") &&
                !_isLoading)
              Padding(
                padding: const EdgeInsets.only(top: 16.0, bottom: 10.0),
                child: Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_errorMessage',
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

            if (_generatedContent.isNotEmpty && !_isLoading)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 32, thickness: 1),
                  const Text(
                    'Generated Content:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8.0),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: SelectableText(
                      _generatedContent,
                      style: const TextStyle(fontSize: 15, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
