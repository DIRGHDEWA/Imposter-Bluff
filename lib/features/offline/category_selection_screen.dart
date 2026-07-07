import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/player.dart';
import '../../core/models/category.dart';
import '../../core/data/mock_categories.dart';
import '../../widgets/neon_button.dart';
import 'pass_and_play_screen.dart';

class CategorySelectionScreen extends StatefulWidget {
  final List<Player> players;
  final List<GameCategory>? initialCategories;
  final int? initialImpostorCount;
  final int? initialDiscussionTime;
  final bool? initialImpostorsKnowEachOther; // NEW

  const CategorySelectionScreen({
    super.key,
    required this.players,
    this.initialCategories,
    this.initialImpostorCount,
    this.initialDiscussionTime,
    this.initialImpostorsKnowEachOther,
  });

  @override
  State<CategorySelectionScreen> createState() => _CategorySelectionScreenState();
}

class _CategorySelectionScreenState extends State<CategorySelectionScreen> {
  final Set<GameCategory> _selectedCategories = {};
  late int _impostorCount;
  late int _discussionTime;
  late bool _impostorsKnowEachOther; // NEW

  @override
  void initState() {
    super.initState();
    if (widget.initialCategories != null) {
      _selectedCategories.addAll(widget.initialCategories!);
    }
    _impostorCount = widget.initialImpostorCount ?? 1;
    _discussionTime = widget.initialDiscussionTime ?? 120;
    _impostorsKnowEachOther = widget.initialImpostorsKnowEachOther ?? false;
  }

  void _toggleCategory(GameCategory category) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_selectedCategories.contains(category)) {
        _selectedCategories.remove(category);
      } else {
        _selectedCategories.add(category);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    int maxImpostors = widget.players.length > 1 ? widget.players.length - 1 : 1;

    return Scaffold(
      appBar: AppBar(title: const Text('SETUP GAME')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: _buildSettingBox(
                    'IMPOSTORS',
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          color: _impostorCount > 1 ? AppColors.accent : Colors.grey,
                          onPressed: () {
                            if (_impostorCount > 1) {
                              HapticFeedback.selectionClick();
                              setState(() => _impostorCount--);
                            }
                          },
                        ),
                        Text('$_impostorCount', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          color: _impostorCount < maxImpostors ? AppColors.secondary : Colors.grey,
                          onPressed: () {
                            if (_impostorCount < maxImpostors) {
                              HapticFeedback.selectionClick();
                              setState(() => _impostorCount++);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildSettingBox(
                    'TIMER',
                    DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _discussionTime,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        items: const [
                          DropdownMenuItem(value: 60, child: Text('60s')),
                          DropdownMenuItem(value: 90, child: Text('90s')),
                          DropdownMenuItem(value: 120, child: Text('120s')),
                          DropdownMenuItem(value: 180, child: Text('180s')),
                        ],
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          setState(() => _discussionTime = val!);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // NEW: Impostors Know Each Other Toggle
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _impostorCount > 1 ? AppColors.secondary.withOpacity(0.5) : Colors.grey.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                    'IMPOSTORS KNOW EACH OTHER',
                    style: TextStyle(
                      color: _impostorCount > 1 ? Colors.white : Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    )
                ),
                Switch(
                  value: _impostorCount > 1 ? _impostorsKnowEachOther : false,
                  activeColor: AppColors.primary,
                  onChanged: _impostorCount > 1 ? (val) {
                    HapticFeedback.selectionClick();
                    setState(() => _impostorsKnowEachOther = val);
                  } : null,
                ),
              ],
            ),
          ),

          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 1.1),
              itemCount: MockData.categories.length,
              itemBuilder: (context, index) {
                final category = MockData.categories[index];
                final isSelected = _selectedCategories.contains(category);

                return GestureDetector(
                  onTap: () => _toggleCategory(category),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary.withOpacity(0.2) : AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isSelected ? AppColors.primary : AppColors.secondary.withOpacity(0.3), width: isSelected ? 3 : 1),
                      boxShadow: isSelected ? [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 15)] : [],
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(category.icon, style: const TextStyle(fontSize: 40)),
                              const SizedBox(height: 12),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Text(category.name, textAlign: TextAlign.center, style: TextStyle(color: isSelected ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.bold, fontSize: 14)),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected) const Positioned(top: 8, right: 8, child: Icon(Icons.check_circle, color: AppColors.primary)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: NeonButton(
              text: _selectedCategories.isEmpty ? 'SELECT A DECK' : 'START GAME',
              color: _selectedCategories.isNotEmpty ? AppColors.primary : Colors.grey,
              icon: Icons.play_arrow,
              onPressed: () {
                if (_selectedCategories.isNotEmpty) {
                  HapticFeedback.heavyImpact();
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => PassAndPlayScreen(
                        players: widget.players,
                        categories: _selectedCategories.toList(),
                        impostorCount: _impostorCount,
                        discussionTime: _discussionTime,
                        impostorsKnowEachOther: _impostorsKnowEachOther, // Passing new setting
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingBox(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.secondary.withOpacity(0.3))),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
          child,
        ],
      ),
    );
  }
}