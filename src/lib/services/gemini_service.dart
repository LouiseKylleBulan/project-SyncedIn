import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:gemini_demo/models/question_model.dart';
import 'package:gemini_demo/models/quiz_customization_options.dart';

class GeminiService {
  static GenerativeModel? _model;
  static bool _isInitialized = false;
  static String? _initializationError;

  static Future<void> initialize() async {
    if (_isInitialized && _model != null) return;
    _isInitialized = false;

    final apiKey = dotenv.env['GEMINI_API_KEY'];

    if (apiKey == null ||
        apiKey.isEmpty ||
        apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
      _initializationError =
          "Gemini API Key not found or not configured in .env file.";
      debugPrint("GeminiService Error: $_initializationError");
      return;
    }

    try {
      _model = GenerativeModel(
        model: 'models/gemini-3-flash-preview',
        apiKey: apiKey,
        safetySettings: [
          SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
        ],
        generationConfig: GenerationConfig(
          temperature: 0.5,
          responseMimeType: 'application/json',
        ),
      );
      _isInitialized = true;
      _initializationError = null;
      debugPrint("GeminiService Initialized Successfully.");
    } catch (e) {
      _initializationError =
          "Failed to initialize Gemini model: ${e.toString()}";
      debugPrint("GeminiService Error: $_initializationError");
    }
  }

  static bool get isServiceInitialized => _isInitialized && _model != null;
  static String? get initializationErrorMessage => _initializationError;

  static Future<QuestionRange> getSuggestedQuestionRange({
    required String sourceText,
  }) async {
    if (!isServiceInitialized) {
      throw Exception("GeminiService is not initialized.");
    }
    if (sourceText.trim().isEmpty) {
      throw ArgumentError("Source text for range suggestion cannot be empty.");
    }

    try {
      final prompt = _buildQuestionRangePrompt(sourceText);
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);

      if (response.text != null && response.text!.isNotEmpty) {
        final jsonResponse = json.decode(response.text!);
        return QuestionRange.fromJson(jsonResponse);
      } else {
        throw Exception(
          "Gemini returned an empty response for range suggestion.",
        );
      }
    } catch (e) {
      debugPrint(
        "GeminiService - getSuggestedQuestionRange Error: $e. Falling back to default range.",
      );
      return QuestionRange(min: 5, max: 25, recommended: 10);
    }
  }

  static String _buildQuestionRangePrompt(String sourceText) {
    return """
    ROLE: You are an expert in educational assessment.
    TASK: Analyze the provided text to determine an appropriate range for the number of quiz questions.

    **ANALYSIS CRITERIA:**
    1.  **Content Density:** How much information is packed into the text?
    2.  **Key Concepts:** Identify the number of distinct, testable concepts.
    3.  **Text Length:** Consider the overall length of the text.

    **CRITICAL OUTPUT FORMAT:**
    *   You MUST reply with a single, valid JSON object and nothing else.
    *   The JSON object must contain three integer keys: "min", "max", and "recommended".
    *   "min": The minimum number of questions to cover the main topics without being trivial. This should not be less than 5.
    *   "max": The maximum number of questions that can be created without becoming repetitive or obscure. This should not exceed 50.
    *   "recommended": The ideal number of questions for a balanced quiz on this material.

    **EXAMPLE:**
    {"min": 10, "max": 50, "recommended": 15}

    ---
    **Source Text to Analyze:**
    \"\"\"
    $sourceText
    \"\"\"
    """;
  }

  static Future<String> generateContent({
    required String sourceText,
    required String generationType,
    String? additionalInstructions,
    QuizCustomizationOptions? quizOptions,
  }) async {
    if (!isServiceInitialized) {
      if (_initializationError != null) {
        throw Exception("GeminiService Error: $_initializationError");
      }
      throw Exception(
        "GeminiService is not initialized. Call GeminiService.initialize() first.",
      );
    }
    if (sourceText.trim().isEmpty) {
      throw ArgumentError("Source text cannot be empty.");
    }

    _model = GenerativeModel(
      model: 'models/gemini-3-flash-preview',
      apiKey: dotenv.env['GEMINI_API_KEY']!,
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
      ],
      generationConfig: GenerationConfig(temperature: 0.5),
    );

    String prompt;
    String instructionSegment =
        additionalInstructions != null &&
                additionalInstructions.trim().isNotEmpty
            ? 'Follow these specific user-provided instructions for this generation: """$additionalInstructions"""\n\n'
            : '';

    if (generationType.toLowerCase() == "reviewer") {
      prompt = _buildStructuredReviewerPrompt(sourceText, instructionSegment);
    } else if (generationType.toLowerCase() == "quiz") {
      if (quizOptions == null) {
        throw ArgumentError(
          "quizOptions must be provided for 'quiz' generation type.",
        );
      }
      prompt = _buildCustomQuizPrompt(
        sourceText,
        quizOptions,
        instructionSegment,
      );
    } else if (generationType.toLowerCase() == "transform_quiz") {
      if (quizOptions == null) {
        throw ArgumentError(
          "quizOptions must be provided for 'transform_quiz' generation type.",
        );
      }
      prompt = _buildQuizTransformPrompt(sourceText, quizOptions);
    } else {
      throw ArgumentError(
        "Invalid generationType. Must be 'reviewer', 'quiz', or 'transform_quiz'.",
      );
    }

    try {
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);

      if (response.text != null && response.text!.isNotEmpty) {
        return response.text!;
      } else {
        debugPrint("GeminiService: Received empty or null response from API.");
        final candidate = response.candidates.firstOrNull;
        if (candidate?.finishReason != FinishReason.stop &&
            candidate?.finishReason != FinishReason.maxTokens) {
          debugPrint(
            "GeminiService: Finish reason: ${candidate?.finishReason}. Safety ratings: ${candidate?.safetyRatings}",
          );
          String safetyIssues =
              candidate?.safetyRatings
                  ?.where((sr) => sr.probability != HarmProbability.negligible)
                  .map((sr) => sr.category.toString())
                  .join(', ') ??
              'unknown';
          if (safetyIssues.isNotEmpty) {
            throw Exception(
              "Content generation blocked due to safety settings. Categories: $safetyIssues",
            );
          }
        }
        throw Exception(
          "Gemini returned an empty response. This might be due to safety filters or other issues.",
        );
      }
    } catch (e) {
      debugPrint("GeminiService - generateContent Error: $e");
      throw Exception(
        "Failed to generate content using Gemini: ${e.toString()}",
      );
    }
  }

  static String _buildQuizTransformPrompt(
    String existingQuestions,
    QuizCustomizationOptions options,
  ) {
    final typeNames = options.questionTypes
        .map((type) {
          switch (type) {
            case QuestionType.multipleChoice:
              return 'MCQ';
            case QuestionType.trueFalse:
              return 'TF';
            case QuestionType.fillInTheBlank:
              return 'FITB';
            default:
              return '';
          }
        })
        .where((s) => s.isNotEmpty)
        .join(', ');

    return """
      ROLE: You are an expert in educational assessment and question transformation.
      TASK: Your task is to transform a given set of questions into a new quiz with different question formats, while preserving the original concepts and question count.

      **CRITICAL DIRECTIVES:**
      1.  **Analyze Input:** Carefully read each question provided in the `<EXISTING_QUESTIONS>` block.
      2.  **Preserve Concepts:** For each question, identify the core concept or fact being tested.
      3.  **Maintain Count:** The new quiz you generate MUST have the EXACT same number of questions as the input.
      4.  **Transform Types:** The new quiz must ONLY contain questions of the following types: [$typeNames]. Distribute these types as evenly as possible throughout the new quiz.
      5.  **Preserve IDs:** Use the same `<ID>` for the transformed question as the original question it was based on (e.g., if you transform Q1, the new question must also have `<ID>Q1</ID>`).
      6.  **Question Type Order:** Make sure to keep the question type order uniform, such as the first questions being multiple-choice followed by true/false and fill-in-the-blank and not mixing them in between each other.

      **CRITICAL OUTPUT FORMAT:**
      *   The entire output MUST be a single `<FORMATTED_QUIZ>` block.
      *   Inside this block, each transformed question MUST be enclosed in `<QUESTION_START>` and `</QUESTION_END>` tags.
      *   Each question MUST have the required tags: `<ID>`, `<TYPE>`, `<TEXT>`, and `<ANSWER>`. For MCQs, also include `<OPTIONS>`.

      **EXAMPLE OF TRANSFORMATION:**
      If an existing question is:
      <QUESTION_START><ID>Q1</ID><TYPE>MCQ</TYPE><TEXT>What is the capital of France?</TEXT><OPTIONS><A>London</A><B>Berlin</B><C>Paris</C><D>Madrid</D></OPTIONS><ANSWER>C</ANSWER></QUESTION_END>
      
      And you are asked to transform it to `TF`:
      Your output for that question should be:
      <QUESTION_START><ID>Q1</ID><TYPE>TF</TYPE><TEXT>The capital of France is Paris.</TEXT><ANSWER>True</ANSWER></QUESTION_END>

      And you are asked to transform it to `FITB`:
      Your output for that question should be:
      <QUESTION_START><ID>Q1</ID><TYPE>FITB</TYPE><TEXT>The capital of France is ____.</TEXT><ANSWER>Paris</ANSWER></QUESTION_END>

      ---

      **Source Questions to Transform:**
      <EXISTING_QUESTIONS>
      $existingQuestions
      </EXISTING_QUESTIONS>

      **Generated Transformed Quiz:**
    """;
  }

  static String _buildStructuredReviewerPrompt(
    String sourceText,
    String instructionSegment,
  ) {
    return """
        ROLE: You are an expert instructional designer.
        TASK: Transform the provided "Source Text" into a structured, topic-based study guide. The output must be a series of self-contained learning topics, each with its own title, content, and a short checkpoint quiz.

        **CRITICAL OUTPUT FORMATTING RULES:**
        The entire output MUST be enclosed in a single `<REVIEWER_UNITS>` block.
        Inside this block, there should be multiple `<UNIT>` blocks.
        Each `<UNIT>` block MUST contain exactly three child tags: `<TITLE>`, `<CONTENT>`, and `<CHECKPOINT_QUIZ>`.

        **DETAILED INSTRUCTIONS FOR EACH TAG:**

        1.  **`<UNIT>` Tag:**
            *   Analyze the "Source Text" and break it down into logical, sequential topics. The number of topics should be appropriate for the length and complexity of the text (e.g., a short text might have 2-3 topics, a long one might have 5-7).
            *   Each distinct topic or major section from the source should become a separate `<UNIT>`.

        2.  **`<TITLE>` Tag:**
            *   Create a concise and descriptive title for the topic that accurately reflects its content.
            *   Example: `<TITLE>The Basics of Photosynthesis</TITLE>`

        3.  **`<CONTENT>` Tag:**
            *   Synthesize the information from the "Source Text" that is relevant to this topic.
            *   The content should be a well-structured summary. Use Markdown for formatting (e.g., bolding for **key terms**, lists with dashes for important points).
            *   The content should be comprehensive enough for a student to understand the unit's topic without referring back to the source text.
            *   Ensure the language of the content matches the language of the "Source Text". Do not translate.

        4.  **`<CHECKPOINT_QUIZ>` Tag:**
            *   Inside this tag, create a complete, self-contained quiz specifically about the information in the unit's `<CONTENT>` block.
            *   This quiz must strictly follow the `<FORMATTED_QUIZ>` structure used for generating standalone quizzes.
            *   Generate 3 to 5 multiple-choice (MCQ) questions.
            *   The quiz must include the `<FORMATTED_QUIZ>` wrapper, and inside it, a `<QUESTION_START>`...`<QUESTION_END>` block for each question.
            *   Each question block needs `<ID>`, `<TYPE>`, `<TEXT>`, `<OPTIONS>` (with <A>, <B>, <C>, <D>), and `<ANSWER>` tags.

        **PERFECT OUTPUT EXAMPLE:**
        <REVIEWER_UNITS>
          <UNIT>
            <TITLE>Introduction to World Capitals</TITLE>
            <CONTENT>
            This topic covers the fundamental concept of capital cities.
            - A **capital city** is the seat of government.
            - France's capital is Paris.
            - Japan's capital is Tokyo.
            </CONTENT>
            <CHECKPOINT_QUIZ>
            <FORMATTED_QUIZ>
              <QUESTION_START>
                <ID>Q1</ID>
                <TYPE>MCQ</TYPE>
                <TEXT>What is the capital of France?</TEXT>
                <OPTIONS>
                  <A>London</A>
                  <B>Berlin</B>
                  <C>Paris</C>
                  <D>Madrid</D>
                </OPTIONS>
                <ANSWER>C</ANSWER>
              </QUESTION_END>
              <QUESTION_START>
                <ID>Q2</ID>
                <TYPE>MCQ</TYPE>
                <TEXT>Which city is the capital of Japan?</TEXT>
                <OPTIONS>
                  <A>Seoul</A>
                  <B>Tokyo</B>
                  <C>Beijing</C>
                  <D>Bangkok</D>
                </OPTIONS>
                <ANSWER>B</ANSWER>
              </QUESTION_END>
            </FORMATTED_QUIZ>
            </CHECKPOINT_QUIZ>
          </UNIT>
        </REVIEWER_UNITS>

        $instructionSegment
        **Source Text:**
        \"\"\"
        $sourceText
        \"\"\"

        **Generated Structured Reviewer:**
        """;
  }

  static String _buildCustomQuizPrompt(
    String sourceText,
    QuizCustomizationOptions options,
    String instructionSegment,
  ) {
    final promptBuffer = StringBuffer();

    promptBuffer.writeln(
      'You are an expert educational content creator and assessment specialist. Your task is to generate a high-quality quiz based on the provided "Source Text".',
    );
    promptBuffer.writeln();
    promptBuffer.writeln('**Primary Directives:**');
    promptBuffer.writeln(
      '1. **Question Source:** A majority of questions MUST be directly answerable from the "Source Text".',
    );
    promptBuffer.writeln(
      '2. **Language Parity:** The quiz MUST be in the same language as the "Source Text".',
    );
    promptBuffer.writeln(
      '3. **Clarity:** Questions must be clear, grammatically correct, and unambiguous.',
    );

    promptBuffer.writeln(
      '4. **Quantity:** Generate EXACTLY ${options.numberOfItems.toInt()} questions.',
    );

    final typeNames = options.questionTypes
        .map((type) {
          switch (type) {
            case QuestionType.multipleChoice:
              return 'MCQ';
            case QuestionType.trueFalse:
              return 'TF';
            case QuestionType.fillInTheBlank:
              return 'FITB';
            default:
              return '';
          }
        })
        .where((s) => s.isNotEmpty)
        .join(', ');

    promptBuffer.writeln(
      '5. **Question Types & Ordering:** The quiz must ONLY contain the following types: $typeNames.',
    );
    promptBuffer.writeln(
      '   **CRITICAL:** You must group questions by type. **DO NOT** mix different types together.',
    );
    promptBuffer.writeln('   Generate the output in this strict order:');
    promptBuffer.writeln('   1. All **MCQ** questions (if requested).');
    promptBuffer.writeln('   2. All **TF** questions (if requested).');
    promptBuffer.writeln('   3. All **FITB** questions (if requested).');
    promptBuffer.writeln();
    promptBuffer.writeln(
      '   **Distribution:** Divide the total number of questions roughly equally among the requested types.',
    );

    String difficultyInstruction = "";
    switch (options.difficulty) {
      case QuizDifficulty.easy:
        difficultyInstruction =
            "The questions should be EASY. Focus on direct recall, basic definitions, and simple facts found explicitly in the text. Avoid complex reasoning.";
        break;
      case QuizDifficulty.medium:
        difficultyInstruction =
            "The questions should be of MEDIUM difficulty. Include a mix of direct factual recall and questions that require understanding relationships between concepts.";
        break;
      case QuizDifficulty.hard:
        difficultyInstruction =
            "The questions should be HARD. Focus on synthesis, application of concepts, analysis, and fine details. Questions should test deep understanding rather than just surface-level memory.";
        break;
    }

    promptBuffer.writeln(
      '6. **Difficulty Level:** ${options.difficulty.name.toUpperCase()}',
    );
    promptBuffer.writeln('   $difficultyInstruction');

    promptBuffer.writeln();

    promptBuffer.writeln('**CRITICAL: Output Format**');
    promptBuffer.writeln(
      'The entire output MUST be a single `<FORMATTED_QUIZ>` block.',
    );
    promptBuffer.writeln();
    promptBuffer.writeln(
      '*   This block is for the application\'s parser. It must ONLY contain `<QUESTION_START>...<QUESTION_END>` blocks.',
    );
    promptBuffer.writeln(
      '*   **DO NOT** include any textual headers (like "Part I: Multiple Choice") or titles inside this block. Only the XML tags.',
    );
    promptBuffer.writeln('*   Every tag MUST be a pair: `<TAG>content</TAG>`.');
    promptBuffer.writeln();
    promptBuffer.writeln('**Tag Structure for Each Question:**');
    promptBuffer.writeln(
      '- `<QUESTION_START>` and `</QUESTION_END>`: Wraps a single question.',
    );
    promptBuffer.writeln('- `<ID>Q_NUMBER</ID>`: e.g., `<ID>Q1</ID>`.');
    promptBuffer.writeln(
      '- `<TYPE>QUESTION_TYPE</TYPE>`: Must be one of: `MCQ`, `TF`, `FITB`.',
    );
    promptBuffer.writeln(
      '- `<TEXT>The full question text here.</TEXT>`: For FITB, use "____" for the blank.',
    );
    promptBuffer.writeln(
      '- `<OPTIONS>` and `</OPTIONS>`: (For MCQ only) A wrapper for the options.',
    );
    promptBuffer.writeln(
      '  - `<A>Option A text</A>` ... `<D>Option D text</D>`',
    );
    promptBuffer.writeln(
      '- `<ANSWER>The correct answer</ANSWER>`: For MCQ, ONLY the letter. For T/F, "True" or "False". For FITB, the word(s) for the blank.',
    );

    promptBuffer.writeln();
    promptBuffer.writeln(instructionSegment);
    promptBuffer.writeln('**Source Text:**');
    promptBuffer.writeln('"""');
    promptBuffer.writeln(sourceText);
    promptBuffer.writeln('"""');
    promptBuffer.writeln();
    promptBuffer.writeln('**Generated Quiz:**');

    return promptBuffer.toString();
  }
}
