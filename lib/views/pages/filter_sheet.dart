import 'package:flutter/material.dart';

/// ألوان موحّدة مع بقية الصفحات
const kLightBlue = Color(0xFFC2EBFF);
const kBlue      = Color(0xFF64ADEF);
const kNavy      = Color(0xFF0C1B4D);

class FilterSheet extends StatefulWidget {
  final String? species; // current selected (أي حالة حروف)
  final List<String> availableSpecies;
  final VoidCallback onClear;
  final void Function(String? species) onApply; // يمرر lowercase أو null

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
  String? _tempSpecies; // نخزّن دائمًا lowercase

  @override
  void initState() {
    super.initState();
    _tempSpecies = widget.species?.toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    // توحيد الأنواع: lowercase + إزالة التكرار + ترتيب
    final normalized = <String>{
      for (final s in widget.availableSpecies) s.trim().toLowerCase()
    }.toList()
      ..sort();

    final options = ['All', ...normalized];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(999),
            ),
          ),

          // header (icon + title)
          Row(
            children: const [
              Icon(Icons.filter_list, color: kBlue),
              SizedBox(width: 8),
              Text(
                'Filter pets',
                style: TextStyle(
                  color: kNavy,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Species dropdown (ستايل حبوب)
          DropdownButtonFormField<String>(
            value: _tempSpecies ?? 'All',
            items: options.map((s) {
              final isAll = s == 'All';
              final value = isAll ? 'All' : s;
              final label = isAll ? 'All' : _titleCase(s);
              return DropdownMenuItem<String>(
                value: value,
                child: Text(label),
              );
            }).toList(),
            onChanged: (v) {
              _tempSpecies = (v == null || v == 'All') ? null : v.toLowerCase();
              setState(() {});
            },
            icon: const Icon(Icons.expand_more, color: kNavy),
            style: const TextStyle(color: kNavy, fontWeight: FontWeight.w600),
            decoration: _pillInputDecoration(
              label: 'Species',
              hint: 'Choose species',
            ),
          ),

          const SizedBox(height: 18),

          // actions
          Row(
            children: [
              TextButton(
                onPressed: widget.onClear,
                style: TextButton.styleFrom(
                  foregroundColor: kBlue,
                  textStyle:
                  const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: const Text('Clear'),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => widget.onApply(_tempSpecies),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Apply'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kBlue,
                  foregroundColor: Colors.white,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static InputDecoration _pillInputDecoration({
    required String label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: kBlue, fontWeight: FontWeight.w700),
      filled: true,
      fillColor: kLightBlue.withOpacity(.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: kLightBlue.withOpacity(.0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kBlue, width: 1.5),
      ),
    );
  }

  String _titleCase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
}
