import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Main widget for the chatbot screen
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

// State class for the chatbot screen
class _ChatbotScreenState extends State<ChatbotScreen>
    with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  late AnimationController _animationController;

  // API Key for Gemini - Replace with your actual API key
  static const String _apiKey = 'AIzaSyDfHHTtZYHZv8MZOtAhFomqaiTWTfgrZ3c';

  // Using stable Gemini 1.5 Flash model (confirmed working)
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';

  // Fallback responses for common agricultural questions
  final Map<String, String> _fallbackResponses = {
    'irrigation':
        '💧 For optimal irrigation, monitor soil moisture levels and water early morning or late evening to reduce evaporation. Consider drip irrigation for water efficiency. You can control your irrigation pods directly from the dashboard!',
    'water level':
        '🌊 Monitor your water tank levels regularly. Critical levels below 10% require immediate attention. Check your dashboard for real-time water level updates and alerts.',
    'rainwater':
        '🌧️ Rainwater harvesting is excellent for sustainable farming! Your system can collect rainwater automatically. Check the dashboard to see daily and monthly collection amounts.',
    'emergency stop':
        '� In case of emergency, you can stop all irrigation systems immediately using the Emergency Stop button on your dashboard. This will halt all active irrigation pods.',
    'pod control':
        '⚡ Your irrigation pods can be controlled remotely! Turn them on/off from the dashboard, set duration timers, and monitor their battery levels and flow rates.',
    'pest':
        '�🐛 For pest control, use integrated pest management (IPM) combining biological controls, crop rotation, and selective pesticides only when necessary.',
    'weather':
        '🌤️ Check weather forecasts regularly and adjust irrigation schedules accordingly. Protect crops from extreme weather with row covers or shade cloth.',
    'soil':
        '🌱 Healthy soil is key to good crops. Test soil pH regularly, add organic matter, and ensure proper drainage for optimal plant growth.',
    'fertilizer':
        '🌿 Use balanced fertilizers based on soil tests. Organic options like compost improve soil structure while providing nutrients.',
    'crop':
        '🌾 Choose crop varieties suited to your climate and soil. Practice crop rotation to maintain soil health and reduce pest problems.',
    'smart farming':
        '🤖 Smart farming uses IoT sensors, automated irrigation, and data analytics to optimize crop yields while reducing water and fertilizer usage.',
    'moisture':
        '💦 Soil moisture levels should be maintained between 40-70% for most crops. Use moisture sensors for accurate monitoring.',
    'temperature':
        '🌡️ Most crops grow best between 18-24°C. Monitor temperature and use shade cloth or greenhouse heating as needed.',
    'humidity':
        '🌫️ Optimal humidity varies by crop but generally 50-70% is ideal. Good ventilation prevents fungal diseases in high humidity.',
    'tank':
        '🏺 Water tanks are essential for irrigation storage. Monitor levels regularly - red indicates critical (below 10%), orange shows low (below 20%), and green means good levels.',
    'battery':
        '🔋 Keep irrigation pod batteries above 20% for reliable operation. Low battery pods may not respond to remote commands properly.',
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    // Add initial welcome message
    _addMessage(
      '🌱 Hello! I\'m your AgriSmart AI Assistant for your smart irrigation system. I can help you with:\n\n'
      '🚰 **Irrigation Control**: Turn pods on/off, set timers, emergency stop\n'
      '🌊 **Water Management**: Monitor tank levels, get low-water alerts\n'
      '🌧️ **Rainwater Harvesting**: Track collection, view rainfall data\n'
      '📊 **Sensor Data**: Interpret moisture, temperature, humidity readings\n'
      '� **Pod Monitoring**: Check battery levels, connection status\n'
      '🌡️ **Environmental Control**: Optimize growing conditions\n'
      '🐛 **Pest & Disease**: Identification and prevention strategies\n'
      '🌾 **Crop Management**: Best practices for hilly terrain farming\n'
      '⚡ **Smart Automation**: IoT system optimization and troubleshooting\n\n'
      'How can I assist you with your smart farming needs today?',
      false,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1419),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: _buildMessagesList(),
          ),
          _buildTypingIndicator(),
          _buildMessageInput(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor:
          const Color(0xFF2E7D32), // Using green theme for agriculture
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade400, Colors.green.shade600],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.agriculture,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AgriSmart AI Assistant',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _isTyping ? 'typing...' : 'Online',
                  style: TextStyle(
                    color: _isTyping ? Colors.lightGreen : Colors.grey[300],
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onPressed: _showOptions,
        ),
      ],
    );
  }

  Widget _buildMessagesList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        return _buildMessageBubble(_messages[index]);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.isUser;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade400, Colors.green.shade600],
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.agriculture,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color:
                    isUser ? const Color(0xFF2E7D32) : const Color(0xFF202C33),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFormattedText(message.text),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(message.timestamp),
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 12,
                        ),
                      ),
                      if (isUser) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.done_all,
                          size: 16,
                          color: Colors.green[300],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    if (!_isTyping) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade400, Colors.green.shade600],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.agriculture,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF202C33),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTypingDot(0),
                const SizedBox(width: 4),
                _buildTypingDot(1),
                const SizedBox(width: 4),
                _buildTypingDot(2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingDot(int index) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: 1 + 0.3 * ((_animationController.value + index * 0.3) % 1.0),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.green[300],
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Color(0xFF202C33),
        border: Border(
          top: BorderSide(color: Color(0xFF3C4043), width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF2A3942),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Ask about irrigation, sensors, crops...',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.mic, color: Colors.grey),
                    onPressed: _showAttachmentOptions,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade400, Colors.green.shade600],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.send,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addMessage(String text, bool isUser, {bool isUpdating = false}) {
    setState(() {
      if (isUpdating && _messages.isNotEmpty && !_messages.last.isUser) {
        // Update the last message if it's from the bot
        final lastMessage = _messages.last;
        _messages.last = ChatMessage(
          text: lastMessage.text + text,
          isUser: false,
          timestamp: lastMessage.timestamp,
        );
      } else {
        // Add a new message
        _messages.add(ChatMessage(
          text: text,
          isUser: isUser,
          timestamp: DateTime.now(),
        ));
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    _addMessage(text, true);

    setState(() => _isTyping = true);
    _animationController.repeat();

    print('🚀 User sent message: $text');
    print('🤖 Calling AI assistant...');

    // Call the backend chatbot API
    _callChatbotAPI(text);

    HapticFeedback.lightImpact();
  }

  // Primary method: Use Gemini API directly
  Future<void> _callChatbotAPI(String message) async {
    try {
      print('Sending message to Gemini API: $message');
      await _callGeminiAPIFallback(message);
    } catch (e) {
      print('Exception in Gemini API call: $e');
      setState(() => _isTyping = false);
      _animationController.stop();
      _addMessage(_getFallbackResponse(message), false);
    }
  }

  // PRIMARY: Direct Gemini API call
  Future<void> _callGeminiAPIFallback(String message) async {
    try {
      final url = Uri.parse('$_baseUrl?key=$_apiKey');
      print('🔍 Making request to: ${url.toString()}');

      final requestBody = {
        'contents': [
          {
            'parts': [
              {
                'text': 'You are an expert agricultural AI assistant for AgriSmart, a smart rainwater harvesting and irrigation system for hilly regions. '
                    'You help farmers optimize their irrigation systems, interpret sensor data (soil moisture, temperature, humidity, rainfall, water level), '
                    'manage crops in terraced farming, control automated irrigation valves, and troubleshoot IoT farming equipment. '
                    'Provide practical, actionable advice specific to smart farming, precision agriculture, and automated irrigation. '
                    'Keep responses helpful and concise. User question: $message'
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.7,
          'topK': 40,
          'topP': 0.95,
          'maxOutputTokens': 2048,
        },
      };

      print(
          '📤 Sending request body: ${json.encode(requestBody).substring(0, 100)}...');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      print('📥 Response status: ${response.statusCode}');
      print(
          '📥 Response body: ${response.body.substring(0, response.body.length > 200 ? 200 : response.body.length)}...');

      setState(() => _isTyping = false);
      _animationController.stop();

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['candidates'] != null && data['candidates'].isNotEmpty) {
          final candidate = data['candidates'][0];
          if (candidate['content'] != null &&
              candidate['content']['parts'] != null &&
              candidate['content']['parts'].isNotEmpty) {
            final content = candidate['content']['parts'][0]['text'];
            print('✅ Successfully got AI response');
            _addMessage(content, false);
            return;
          }
        }
        print('⚠️ No valid content in response');
      } else {
        print('❌ API Error: ${response.statusCode} - ${response.body}');
      }

      // If Gemini API fails
      print('🔄 Falling back to predefined responses');
      _addMessage(_getFallbackResponse(message), false);
    } catch (e) {
      setState(() => _isTyping = false);
      _animationController.stop();
      print('💥 Gemini API exception: $e');
      _addMessage(_getFallbackResponse(message), false);
    }
  }

  String _getFallbackResponse(String message) {
    final lowercaseMessage = message.toLowerCase();

    // Check for keywords in the message and return appropriate fallback
    for (final keyword in _fallbackResponses.keys) {
      if (lowercaseMessage.contains(keyword)) {
        return _fallbackResponses[keyword]!;
      }
    }

    // Context-specific fallback for AgriSmart system
    return '🌾 I\'m here to help with your AgriSmart irrigation system! You can ask me about:\n\n'
        '💧 **Irrigation Control**: Turn pods on/off, set timers, emergency stop\n'
        '🌊 **Water Levels**: Monitor tank status, get alerts, conservation tips\n'
        '🌧️ **Rainwater Harvesting**: Collection monitoring and optimization\n'
        '📊 **Sensor Readings**: Moisture, temperature, humidity interpretation\n'
        '🔋 **Pod Management**: Battery monitoring, connectivity troubleshooting\n'
        '🌱 **Crop Management**: Terraced farming in hilly regions\n'
        '⚡ **Smart Automation**: IoT system optimization and control\n'
        '🐛 **Pest Prevention**: Integrated management strategies\n'
        '� **Best Practices**: Sustainable farming techniques\n\n'
        'Try asking: "How do I control my irrigation?" or "Check water levels"';
  }

  Widget _buildFormattedText(String text) {
    final spans = <TextSpan>[];
    final parts = text.split('**');

    for (int i = 0; i < parts.length; i++) {
      if (i % 2 == 0) {
        // Regular text
        spans.add(TextSpan(
          text: parts[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            height: 1.4,
          ),
        ));
      } else {
        // Bold text (between **)
        spans.add(TextSpan(
          text: parts[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            height: 1.4,
            fontWeight: FontWeight.bold,
          ),
        ));
      }
    }

    return SelectableText.rich(
      TextSpan(children: spans),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dateTime.day}/${dateTime.month}';
    }
  }

  void _showOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF202C33),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.clear_all, color: Colors.white),
              title: const Text('Clear Chat',
                  style: TextStyle(color: Colors.white)),
              onTap: _clearChat,
            ),
            ListTile(
              leading: const Icon(Icons.help, color: Colors.white),
              title: const Text('Help', style: TextStyle(color: Colors.white)),
              onTap: _showHelp,
            ),
            ListTile(
              leading: const Icon(Icons.info, color: Colors.white),
              title: const Text('About AgriSmart AI',
                  style: TextStyle(color: Colors.white)),
              onTap: _showAbout,
            ),
          ],
        ),
      ),
    );
  }

  void _showAttachmentOptions() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Voice input feature coming soon!'),
        backgroundColor: Color(0xFF2E7D32),
      ),
    );
  }

  void _clearChat() {
    Navigator.pop(context);
    setState(() {
      _messages.clear();
      _addMessage(
        '🌱 Chat cleared! How can I help you with your AgriSmart irrigation system?',
        false,
      );
    });
  }

  void _showHelp() {
    Navigator.pop(context);
    _addMessage(
      '🌾 Here are some things you can ask me about your AgriSmart system:\n\n'
      '💧 **Irrigation Control:**\n'
      '• "How do I turn on irrigation for my tomatoes?"\n'
      '• "Set irrigation timer for 30 minutes"\n'
      '• "Emergency stop all irrigation systems"\n'
      '• "Why is my irrigation pod offline?"\n\n'
      '🌊 **Water Management:**\n'
      '• "Check my water tank levels"\n'
      '• "What does red tank status mean?"\n'
      '• "How much water do I have remaining?"\n'
      '• "Water conservation tips for farming"\n\n'
      '�️ **Rainwater Harvesting:**\n'
      '• "How much rainwater did I collect today?"\n'
      '• "When was the last rainfall?"\n'
      '• "Optimize my rainwater collection system"\n\n'
      '📊 **Sensor Monitoring:**\n'
      '• "My soil moisture sensor shows 25%, what should I do?"\n'
      '• "Interpreting temperature and humidity readings"\n'
      '• "Why is my pod battery low?"\n\n'
      '🌱 **Smart Farming:**\n'
      '• "Best irrigation schedule for hilly terrain"\n'
      '• "Crop rotation strategies for terraces"\n'
      '• "IoT sensor troubleshooting tips"',
      false,
    );
  }

  void _showAbout() {
    Navigator.pop(context);
    _addMessage(
      '🤖 **About AgriSmart AI Assistant**\n\n'
      'I\'m your dedicated AI assistant for the AgriSmart smart rainwater harvesting and irrigation system. I\'m specifically designed to help you:\n\n'
      '🎯 **Optimize** your automated irrigation for hilly terrain farming\n'
      '📈 **Analyze** sensor data from your IoT network\n'
      '🌿 **Manage** crops in terraced environments\n'
      '⚙️ **Troubleshoot** your Arduino and Raspberry Pi systems\n'
      '💡 **Provide** smart farming best practices\n\n'
      'I combine agricultural expertise with knowledge of your specific IoT setup to give you the most relevant advice for your smart farming needs.\n\n'
      '🌱 Ready to help you grow smarter!',
      false,
    );
  }
}

// Data class for a single chat message
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}
