import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AIChatbotScreen extends StatefulWidget {
  final String? initialDataForSimplifier;

  const AIChatbotScreen({super.key, this.initialDataForSimplifier});

  @override
  State<AIChatbotScreen> createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  // Core chat state
  String _apiKey = 'AIzaSyDfHHTtZYHZv8MZOtAhFomqaiTWTfgrZ3c';
  final List<ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  bool _loading = false;
  final ScrollController _scrollController = ScrollController();

  // Feature states
  bool _isSchedulerOpen = false;
  bool _isMarketWatchOpen = false;
  bool _isWeatherAdvisorOpen = false;
  bool _isFertilizerCalcOpen = false;
  bool _isDataSimplifierOpen = false;

  // Input controllers for features
  final TextEditingController _cropNameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _marketCropController = TextEditingController();
  final TextEditingController _marketLocationController =
      TextEditingController();
  final TextEditingController _weatherLocationController =
      TextEditingController();
  final TextEditingController _fertilizerCropController =
      TextEditingController();
  final TextEditingController _growthStageController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _dataTextController = TextEditingController();

  // Feature result states
  String _schedule = '';
  String _marketAnalysis = '';
  String _weatherReport = '';
  String _calculation = '';
  String _simplifiedData = '';

  // Loading states
  bool _generatingSchedule = false;
  bool _generatingAnalysis = false;
  bool _generatingReport = false;
  bool _calculating = false;
  bool _simplifying = false;

  @override
  void initState() {
    super.initState();
    _dataTextController.text = widget.initialDataForSimplifier ?? '';
    _addWelcomeMessage();
  }

  void _addWelcomeMessage() {
    _messages.add(ChatMessage(
      text:
          "Welcome! I'm your AgriChat Assistant. Feel free to ask a question or use one of the specialized AI tools below.",
      isUser: false,
    ));
  }

  Future<void> _getBotResponse(String userMessage) async {
    setState(() {
      _loading = true;
    });

    final conversation = _messages
        .map((msg) => {
              'role': msg.isUser ? 'user' : 'model',
              'parts': [
                {'text': msg.text}
              ]
            })
        .toList();

    conversation.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ]
    });

    final systemInstruction = {
      'parts': [
        {
          'text':
              "You are a knowledgeable farming assistant specializing in crops. Provide advice, answer questions, and discuss topics related to agriculture, cultivation, harvesting, and crop management. Your tone should be helpful and expert."
        }
      ]
    };

    final apiUrl =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-05-20:generateContent?key=$_apiKey';

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': conversation,
          'systemInstruction': systemInstruction,
        }),
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['error']?['message'] ?? 'API call failed');
      }

      final result = jsonDecode(response.body);
      final botResponse =
          result['candidates']?[0]?['content']?['parts']?[0]?['text'];

      if (botResponse != null) {
        setState(() {
          _messages.add(ChatMessage(text: botResponse, isUser: false));
        });
        _scrollToBottom();
      } else {
        throw Exception("No valid response received");
      }
    } catch (err) {
      setState(() {
        _messages.add(ChatMessage(
          text: 'Error: ${err.toString()}',
          isUser: false,
          isError: true,
        ));
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _makeGeminiRequest({
    required String prompt,
    required Function(String) onSuccess,
    required Function(String) onError,
    required VoidCallback onComplete,
  }) async {
    final apiUrl =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-05-20:generateContent?key=$_apiKey';
    final payload = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
    };

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['error']?['message'] ?? 'API request failed');
      }

      final result = jsonDecode(response.body);
      final resultText =
          result['candidates']?[0]?['content']?['parts']?[0]?['text'];

      if (resultText != null) {
        onSuccess(resultText);
      } else {
        throw Exception("No valid response received");
      }
    } catch (err) {
      onError(err.toString());
    } finally {
      onComplete();
    }
  }

  void _generatePlantingSchedule() async {
    if (_cropNameController.text.isEmpty || _locationController.text.isEmpty) {
      setState(() {
        _schedule = "Please enter both a crop and a location.";
      });
      return;
    }

    setState(() {
      _generatingSchedule = true;
      _schedule = '';
    });

    final now = DateTime.now();
    final prompt =
        '''You are an expert agronomist. Based on the current date ${now.day}/${now.month}/${now.year}, generate a comprehensive planting and care schedule for growing '${_cropNameController.text}' in '${_locationController.text}'.

Include these sections:
- **Optimal Planting Window**
- **Land Preparation**
- **Sowing/Transplanting**
- **Growth Stages & Care**
- **Watering Schedule**
- **Fertilization Plan**
- **Pest & Disease Management**

Format with clear headings and actionable advice.''';

    await _makeGeminiRequest(
      prompt: prompt,
      onSuccess: (result) => setState(() => _schedule = result),
      onError: (error) => setState(() => _schedule = 'Error: $error'),
      onComplete: () => setState(() => _generatingSchedule = false),
    );
  }

  void _getMarketAnalysis() async {
    if (_marketCropController.text.isEmpty ||
        _marketLocationController.text.isEmpty) {
      setState(() {
        _marketAnalysis = "Please enter both a crop and a market location.";
      });
      return;
    }

    setState(() {
      _generatingAnalysis = true;
      _marketAnalysis = '';
    });

    final prompt =
        '''You are an agricultural market analyst. Find the current wholesale market price for '${_marketCropController.text}' in or near '${_marketLocationController.text}'. 

Provide:
- Price range (min, max, average)
- Date of report
- Recent price trend summary

Be specific and practical for farmers.''';

    await _makeGeminiRequest(
      prompt: prompt,
      onSuccess: (result) => setState(() => _marketAnalysis = result),
      onError: (error) => setState(() => _marketAnalysis = 'Error: $error'),
      onComplete: () => setState(() => _generatingAnalysis = false),
    );
  }

  void _getWeatherAdvice() async {
    if (_weatherLocationController.text.isEmpty) {
      setState(() {
        _weatherReport = "Please enter a location.";
      });
      return;
    }

    setState(() {
      _generatingReport = true;
      _weatherReport = '';
    });

    final prompt =
        '''You are an agro-meteorologist. Find the 5-day weather forecast for '${_weatherLocationController.text}' and provide farming advice.

Cover:
- **Irrigation Planning**
- **Pest & Disease Alerts**
- **Fertilizer Application**
- **Harvesting/Planting Windows**

Explain why the forecast suggests these actions.''';

    await _makeGeminiRequest(
      prompt: prompt,
      onSuccess: (result) => setState(() => _weatherReport = result),
      onError: (error) => setState(() => _weatherReport = 'Error: $error'),
      onComplete: () => setState(() => _generatingReport = false),
    );
  }

  void _getFertilizerCalculation() async {
    if (_fertilizerCropController.text.isEmpty ||
        _growthStageController.text.isEmpty ||
        _areaController.text.isEmpty) {
      setState(() {
        _calculation =
            "Please fill in all fields: crop, growth stage, and area.";
      });
      return;
    }

    setState(() {
      _calculating = true;
      _calculation = '';
    });

    final prompt =
        '''You are an agricultural scientist. A farmer needs fertilizer recommendations:

- Crop: '${_fertilizerCropController.text}'
- Growth Stage: '${_growthStageController.text}'
- Area: '${_areaController.text}'

Provide:
1. **Recommended NPK Ratio**
2. **Application Rates** (kg for specified area)
3. **Common Fertilizer Suggestions** (Urea, DAP, MOP with calculations)
4. **Application Instructions**

Be specific and practical.''';

    await _makeGeminiRequest(
      prompt: prompt,
      onSuccess: (result) => setState(() => _calculation = result),
      onError: (error) => setState(() => _calculation = 'Error: $error'),
      onComplete: () => setState(() => _calculating = false),
    );
  }

  void _getSimplifiedData() async {
    if (_dataTextController.text.trim().isEmpty) {
      setState(() {
        _simplifiedData = "Please paste data into the text area.";
      });
      return;
    }

    setState(() {
      _simplifying = true;
      _simplifiedData = '';
    });

    final prompt =
        '''You are an agricultural advisor skilled at explaining complex data to farmers in simple language.

Here is the farm data:
---BEGIN DATA---
${_dataTextController.text}
---END DATA---

Provide a simple, clear explanation of what this data means. Avoid jargon. Start with the most important conclusion first, then explain details. Give actionable insights farmers can use immediately.''';

    await _makeGeminiRequest(
      prompt: prompt,
      onSuccess: (result) => setState(() => _simplifiedData = result),
      onError: (error) => setState(() => _simplifiedData = 'Error: $error'),
      onComplete: () => setState(() => _simplifying = false),
    );
  }

  void _handleSend() {
    if (_inputController.text.trim().isNotEmpty && !_loading) {
      final userMessage =
          ChatMessage(text: _inputController.text, isUser: true);
      setState(() {
        _messages.add(userMessage);
      });
      _getBotResponse(_inputController.text);
      _inputController.clear();
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: Stack(
        children: [
          _buildChatScreen(),
          // Modals
          if (_isSchedulerOpen)
            _buildFeatureModal(
              title: 'Planting Scheduler',
              icon: Icons.schedule,
              onClose: () => setState(() {
                _isSchedulerOpen = false;
                _schedule = '';
                _generatingSchedule = false;
              }),
              content: _buildSchedulerContent(),
            ),
          if (_isMarketWatchOpen)
            _buildFeatureModal(
              title: 'Market Watch',
              icon: Icons.trending_up,
              onClose: () => setState(() {
                _isMarketWatchOpen = false;
                _marketAnalysis = '';
                _generatingAnalysis = false;
              }),
              content: _buildMarketContent(),
            ),
          if (_isWeatherAdvisorOpen)
            _buildFeatureModal(
              title: 'Smart Weather Advisor',
              icon: Icons.cloud,
              onClose: () => setState(() {
                _isWeatherAdvisorOpen = false;
                _weatherReport = '';
                _generatingReport = false;
              }),
              content: _buildWeatherContent(),
            ),
          if (_isFertilizerCalcOpen)
            _buildFeatureModal(
              title: 'Fertilizer Calculator',
              icon: Icons.science,
              onClose: () => setState(() {
                _isFertilizerCalcOpen = false;
                _calculation = '';
                _calculating = false;
              }),
              content: _buildFertilizerContent(),
            ),
          if (_isDataSimplifierOpen)
            _buildFeatureModal(
              title: 'Data Simplifier',
              icon: Icons.description,
              onClose: () => setState(() {
                _isDataSimplifierOpen = false;
                _simplifiedData = '';
                _simplifying = false;
              }),
              content: _buildDataSimplifierContent(),
            ),
        ],
      ),
    );
  }

  Widget _buildChatScreen() {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        title: const Text('AgriChat Assistant'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_loading ? 1 : 0),
              itemBuilder: (context, index) {
                if (_loading && index == _messages.length) {
                  return _buildLoadingIndicator();
                }
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: message.isUser
              ? Colors.green
              : message.isError
                  ? Colors.red
                  : Colors.grey[800],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message.text,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
            ),
            SizedBox(width: 8),
            Text('Thinking...', style: TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[800],
        border: Border(top: BorderSide(color: Colors.grey[700]!, width: 1)),
      ),
      child: Column(
        children: [
          // AI Tools Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildToolButton(
                  icon: Icons.schedule,
                  label: 'Planting\nSchedule',
                  onTap: () => setState(() => _isSchedulerOpen = true),
                ),
                _buildToolButton(
                  icon: Icons.trending_up,
                  label: 'Market\nWatch',
                  onTap: () => setState(() => _isMarketWatchOpen = true),
                ),
                _buildToolButton(
                  icon: Icons.cloud,
                  label: 'Weather\nAdvisor',
                  onTap: () => setState(() => _isWeatherAdvisorOpen = true),
                ),
                _buildToolButton(
                  icon: Icons.science,
                  label: 'Fertilizer\nCalc',
                  onTap: () => setState(() => _isFertilizerCalcOpen = true),
                ),
                _buildToolButton(
                  icon: Icons.description,
                  label: 'Data\nSimplifier',
                  onTap: () => setState(() => _isDataSimplifierOpen = true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Text Input Row
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Ask a question or use an AI tool...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    filled: true,
                    fillColor: Colors.grey[700],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onSubmitted: (_) => _handleSend(),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton(
                onPressed: _loading ? null : _handleSend,
                backgroundColor: _loading ? Colors.grey : Colors.green,
                mini: true,
                child: const Icon(Icons.send, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.green, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.green, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureModal({
    required String title,
    required IconData icon,
    required Widget content,
    required VoidCallback onClose,
  }) {
    return Material(
      color: Colors.black54,
      child: Center(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
            maxWidth: MediaQuery.of(context).size.width * 0.9,
          ),
          decoration: BoxDecoration(
            color: Colors.grey[800],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, color: Colors.green),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onClose,
                      icon: Icon(Icons.close, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: content,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSchedulerContent() {
    return _schedule.isNotEmpty
        ? SingleChildScrollView(
            child: Text(_schedule, style: const TextStyle(color: Colors.white)),
          )
        : Column(
            children: [
              _buildTextField(
                  _cropNameController, 'Crop Name', 'e.g., Tomatoes'),
              const SizedBox(height: 16),
              _buildTextField(
                  _locationController, 'Location', 'e.g., Tamil Nadu'),
              const SizedBox(height: 24),
              _buildActionButton(
                'Generate Schedule',
                _generatingSchedule,
                'Generating Schedule...',
                _generatePlantingSchedule,
              ),
            ],
          );
  }

  Widget _buildMarketContent() {
    return _marketAnalysis.isNotEmpty
        ? SingleChildScrollView(
            child: Text(_marketAnalysis,
                style: const TextStyle(color: Colors.white)),
          )
        : Column(
            children: [
              _buildTextField(
                  _marketCropController, 'Crop Name', 'e.g., Paddy Rice'),
              const SizedBox(height: 16),
              _buildTextField(_marketLocationController, 'Market Location',
                  'e.g., Chennai'),
              const SizedBox(height: 24),
              _buildActionButton(
                'Get Market Prices',
                _generatingAnalysis,
                'Getting Prices...',
                _getMarketAnalysis,
              ),
            ],
          );
  }

  Widget _buildWeatherContent() {
    return _weatherReport.isNotEmpty
        ? SingleChildScrollView(
            child: Text(_weatherReport,
                style: const TextStyle(color: Colors.white)),
          )
        : Column(
            children: [
              _buildTextField(
                  _weatherLocationController, 'Location', 'e.g., Tamil Nadu'),
              const SizedBox(height: 24),
              _buildActionButton(
                'Get Weather Advice',
                _generatingReport,
                'Getting Forecast...',
                _getWeatherAdvice,
              ),
            ],
          );
  }

  Widget _buildFertilizerContent() {
    return _calculation.isNotEmpty
        ? SingleChildScrollView(
            child:
                Text(_calculation, style: const TextStyle(color: Colors.white)),
          )
        : Column(
            children: [
              _buildTextField(
                  _fertilizerCropController, 'Crop Name', 'e.g., Rice'),
              const SizedBox(height: 16),
              _buildTextField(
                  _growthStageController, 'Growth Stage', 'e.g., Tillering'),
              const SizedBox(height: 16),
              _buildTextField(_areaController, 'Area', 'e.g., 2 acres'),
              const SizedBox(height: 24),
              _buildActionButton(
                'Calculate Fertilizer',
                _calculating,
                'Calculating...',
                _getFertilizerCalculation,
              ),
            ],
          );
  }

  Widget _buildDataSimplifierContent() {
    return _simplifiedData.isNotEmpty
        ? SingleChildScrollView(
            child: Text(_simplifiedData,
                style: const TextStyle(color: Colors.white)),
          )
        : Column(
            children: [
              Expanded(
                child: TextField(
                  controller: _dataTextController,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Paste your farm data here...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    filled: true,
                    fillColor: Colors.grey[700],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                'Simplify Data',
                _simplifying,
                'Simplifying...',
                _getSimplifiedData,
              ),
            ],
          );
  }

  Widget _buildTextField(
      TextEditingController controller, String label, String hint) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.green),
        hintStyle: TextStyle(color: Colors.grey[400]),
        filled: true,
        fillColor: Colors.grey[700],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildActionButton(
      String text, bool isLoading, String loadingText, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(loadingText),
                ],
              )
            : Text(text),
      ),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _cropNameController.dispose();
    _locationController.dispose();
    _marketCropController.dispose();
    _marketLocationController.dispose();
    _weatherLocationController.dispose();
    _fertilizerCropController.dispose();
    _growthStageController.dispose();
    _areaController.dispose();
    _dataTextController.dispose();
    super.dispose();
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isError;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
  });
}
