import 'package:flutter/material.dart';

class FilterSheet extends StatefulWidget {
  final String? species;                 // الفلتر الوحيد
  final List<String> availableSpecies;   // الخيارات
  final VoidCallback onClear;            // زر مسح
  final void Function(String? species) onApply; // تطبيق

  const FilterSheet({
    super.key,
    required this.species,
    required this.availableSpecies,
    required this.onClear,
    required this.onApply,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  String? _tempSpecies;

  @override
  void initState() {
    super.initState();
    _tempSpecies = widget.species;
  }

  @override
  Widget build(BuildContext context) {
    final speciesOptions = ['All', ...widget.availableSpecies];

    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: 16 + MediaUtils.viewInsetsBottom(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Filter pets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: _tempSpecies ?? 'All',
            items: speciesOptions
                .map((s) => DropdownMenuItem<String>(
              value: s == 'All' ? 'All' : s,
              child: Text(s),
            ))
                .toList(),
            onChanged: (v) => _tempSpecies = (v == null || v == 'All') ? null : v,
            decoration: const InputDecoration(
              labelText: 'Species',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),
          Row(
            children: [
              TextButton(onPressed: widget.onClear, child: const Text('Clear')),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => widget.onApply(_tempSpecies),
                icon: const Icon(Icons.check),
                label: const Text('Apply'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// util صغير لتفادي تكرار استدعاء MediaQuery في أماكن كثيرة
class MediaUtils {
  static double viewInsetsBottom(BuildContext context) =>
      MediaQuery.of(context).viewInsets.bottom;
}
