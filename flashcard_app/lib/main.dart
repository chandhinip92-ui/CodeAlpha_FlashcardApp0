import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';

const String baseUrl = "http://localhost:2000";

class Flashcard {
  int? id;
  String question;
  String answer;

  Flashcard({this.id, required this.question, required this.answer});

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      id: json['id'],
      question: json['question'],
      answer: json['answer'],
    );
  }
}

void main() {
  runApp(const FlashcardApp());
}

class FlashcardApp extends StatelessWidget {
  const FlashcardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Flashcards",
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Georgia',
        scaffoldBackgroundColor: const Color(0xFF0F0F1A),
      ),
      home: const FlashcardHome(),
    );
  }
}

class FlashcardHome extends StatefulWidget {
  const FlashcardHome({super.key});

  @override
  State<FlashcardHome> createState() => _FlashcardHomeState();
}

class _FlashcardHomeState extends State<FlashcardHome>
    with SingleTickerProviderStateMixin {
  List<Flashcard> cards = [];
  int currentIndex = 0;
  bool isFlipped = false;

  late AnimationController _controller;
  late Animation<double> _animation;

  // Color palette for card fronts — cycles through cards
  final List<List<Color>> _cardGradients = [
    [const Color(0xFF6C63FF), const Color(0xFF3B2DB5)],
    [const Color(0xFF11998e), const Color(0xFF38ef7d)],
    [const Color(0xFFf7971e), const Color(0xFFffd200)],
    [const Color(0xFFe96c75), const Color(0xFF9b59b6)],
    [const Color(0xFF4facfe), const Color(0xFF00f2fe)],
  ];

  List<Color> get _currentGradient =>
      _cardGradients[currentIndex % _cardGradients.length];

  @override
  void initState() {
    super.initState();
    fetchCards();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> fetchCards() async {
    final res = await http.get(Uri.parse("$baseUrl/flashcards"));
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      setState(() {
        cards = data.map((e) => Flashcard.fromJson(e)).toList();
        currentIndex = currentIndex.clamp(0, (data.length - 1).clamp(0, 999));
        isFlipped = false;
      });
    }
  }

  void flipCard() {
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    setState(() => isFlipped = !isFlipped);
  }

  void nextCard() {
    if (currentIndex < cards.length - 1) {
      setState(() {
        currentIndex++;
        isFlipped = false;
        _controller.reset();
      });
    }
  }

  void prevCard() {
    if (currentIndex > 0) {
      setState(() {
        currentIndex--;
        isFlipped = false;
        _controller.reset();
      });
    }
  }
  void _showCardDialog({bool isEdit = false}) {
    final qCtrl = TextEditingController(
        text: isEdit ? cards[currentIndex].question : '');
    final aCtrl = TextEditingController(
        text: isEdit ? cards[currentIndex].answer : '');

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1C1C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEdit ? "Edit Card" : "New Flashcard",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),
              _dialogField(controller: qCtrl, label: "Question"),
              const SizedBox(height: 14),
              _dialogField(controller: aCtrl, label: "Answer"),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white54,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text("Cancel"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (isEdit) {
                          await http.put(
                            Uri.parse(
                                "$baseUrl/flashcards/${cards[currentIndex].id}"),
                            headers: {"Content-Type": "application/json"},
                            body: jsonEncode({
                              "question": qCtrl.text,
                              "answer": aCtrl.text,
                            }),
                          );
                        } else {
                          await http.post(
                            Uri.parse("$baseUrl/flashcards"),
                            headers: {"Content-Type": "application/json"},
                            body: jsonEncode({
                              "question": qCtrl.text,
                              "answer": aCtrl.text,
                            }),
                          );
                        }
                        if (context.mounted) Navigator.pop(context);
                        fetchCards();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6C63FF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: Text(isEdit ? "Save" : "Add"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _dialogField(
      {required TextEditingController controller, required String label}) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      maxLines: label == "Answer" ? 3 : 1,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF2A2A3E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFF6C63FF), width: 1.5),
        ),
      ),
    );
  }
  void _confirmDelete() {
    if (cards.isEmpty) return;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1C1C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.delete_outline_rounded,
                  color: Color(0xFFFF6B6B), size: 48),
              const SizedBox(height: 16),
              const Text(
                "Delete this card?",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                "This action cannot be undone.",
                style: TextStyle(color: Colors.white38, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.white54,
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text("Cancel"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await http.delete(Uri.parse(
                            "$baseUrl/flashcards/${cards[currentIndex].id}"));
                        if (context.mounted) Navigator.pop(context);
                        fetchCards();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6B6B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text("Delete"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Flashcards",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                      if (cards.isNotEmpty)
                        Text(
                          "${cards.length} card${cards.length == 1 ? '' : 's'}",
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 13),
                        ),
                    ],
                  ),
                  // Add button
                  GestureDetector(
                    onTap: () => _showCardDialog(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C63FF), Color(0xFF3B2DB5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6C63FF).withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: const Icon(Icons.add_rounded,
                          color: Colors.white, size: 26),
                    ),
                  ),
                ],
              ),
            ),

            // ── Empty State ─────────────────────────────────────────────────
            if (cards.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C1C2E),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(Icons.style_outlined,
                            color: Color(0xFF6C63FF), size: 44),
                      ),
                      const SizedBox(height: 20),
                      const Text("No cards yet",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text("Tap + to add your first flashcard",
                          style: TextStyle(
                              color: Colors.white38, fontSize: 14)),
                    ],
                  ),
                ),
              )
            else ...[
              // ── Progress Bar ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Card ${currentIndex + 1} of ${cards.length}",
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12),
                        ),
                        Text(
                          isFlipped ? "Answer" : "Question",
                          style: TextStyle(
                            color: isFlipped
                                ? const Color(0xFF38ef7d)
                                : const Color(0xFF6C63FF),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: cards.isEmpty
                            ? 0
                            : (currentIndex + 1) / cards.length,
                        backgroundColor: const Color(0xFF2A2A3E),
                        valueColor: AlwaysStoppedAnimation<Color>(
                            _currentGradient[0]),
                        minHeight: 4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Flip Card ────────────────────────────────────────────────
              GestureDetector(
                onTap: flipCard,
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, _) {
                    final angle = _animation.value * pi;
                    final showFront = angle < pi / 2;

                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(angle),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        height: 260,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            colors: showFront
                                ? _currentGradient
                                : [
                                    const Color(0xFF1C1C2E),
                                    const Color(0xFF2A2A3E)
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (showFront
                                      ? _currentGradient[0]
                                      : const Color(0xFF6C63FF))
                                  .withOpacity(0.30),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            )
                          ],
                        ),
                        child: Stack(
                          children: [
                            // Decorative circle
                            Positioned(
                              right: -30,
                              top: -30,
                              child: Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.06),
                                ),
                              ),
                            ),
                            Positioned(
                              left: -20,
                              bottom: -20,
                              child: Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.04),
                                ),
                              ),
                            ),
                            // Label
                            Positioned(
                              top: 18,
                              left: 20,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.rotationY(
                                      showFront ? 0 : pi),
                                  child: Text(
                                    showFront ? "Q" : "A",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Main text
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.rotationY(
                                      showFront ? 0 : pi),
                                  child: Text(
                                    showFront
                                        ? cards[currentIndex].question
                                        : cards[currentIndex].answer,
                                    style: TextStyle(
                                      fontSize: 20,
                                      color: showFront
                                          ? Colors.white
                                          : const Color(0xFFE0E0FF),
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                            // Tap hint
                            Positioned(
                              bottom: 14,
                              right: 18,
                              child: Transform(
                                alignment: Alignment.center,
                                transform:
                                    Matrix4.rotationY(showFront ? 0 : pi),
                                child: Row(
                                  children: [
                                    Icon(Icons.touch_app_rounded,
                                        color:
                                            Colors.white.withOpacity(0.4),
                                        size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Tap to flip",
                                      style: TextStyle(
                                        color:
                                            Colors.white.withOpacity(0.4),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 28),

              // ── Navigation Row ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _navButton(
                      icon: Icons.arrow_back_ios_rounded,
                      onTap: currentIndex > 0 ? prevCard : null,
                      tooltip: "Previous",
                    ),
                    // Flip button center
                    GestureDetector(
                      onTap: flipCard,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _currentGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _currentGradient[0].withOpacity(0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            )
                          ],
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.flip_rounded,
                                color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text(
                              "Flip",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _navButton(
                      icon: Icons.arrow_forward_ios_rounded,
                      onTap: currentIndex < cards.length - 1
                          ? nextCard
                          : null,
                      tooltip: "Next",
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Edit / Delete ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: _actionButton(
                        icon: Icons.edit_rounded,
                        label: "Edit",
                        color: const Color(0xFF4facfe),
                        onTap: () => _showCardDialog(isEdit: true),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _actionButton(
                        icon: Icons.delete_outline_rounded,
                        label: "Delete",
                        color: const Color(0xFFFF6B6B),
                        onTap: _confirmDelete,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // ── Dot indicators ──────────────────────────────────────────
              if (cards.length <= 12)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      cards.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == currentIndex ? 20 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == currentIndex
                              ? _currentGradient[0]
                              : Colors.white24,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _navButton({
    required IconData icon,
    VoidCallback? onTap,
    required String tooltip,
  }) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: enabled
              ? const Color(0xFF1C1C2E)
              : const Color(0xFF14141F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: enabled
                ? const Color(0xFF2A2A3E)
                : const Color(0xFF1C1C2E),
          ),
        ),
        child: Icon(
          icon,
          color: enabled ? Colors.white70 : Colors.white24,
          size: 20,
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}