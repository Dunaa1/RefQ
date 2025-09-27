import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// ألوان موحّدة مع بقية الصفحات
const kLightBlue = Color(0xFFC2EBFF);
const kBlue      = Color(0xFF64ADEF);
const kNavy      = Color(0xFF0C1B4D);

class FilterSheet extends StatefulWidget {
  final String? species; // القيمة المختارة حاليًا (أي حالة حروف)
  final VoidCallback onClear;
  final void Function(String? species) onApply; // يمرّر lowercase أو null

  const FilterSheet({
    super.key,
    required this.species,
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
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('type')                 // <-- الكوليكشن الصحيح
          .orderBy('species', descending: false) // <-- الترتيب على خاصية species
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _sheetScaffold(
            context,
            body: const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snap.hasError) {
          return _sheetScaffold(
            context,
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Failed to load species: ${snap.error}',
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        // استخرج species: إن ما وُجدت، نستخدم doc.id
        final set = <String>{};
        for (final d in snap.data!.docs) {
          final data    = d.data();
          final raw     = (data['species'] as String?)?.trim(); // <-- الحقل species
          final value   = (raw == null || raw.isEmpty) ? d.id : raw;
          if (value.trim().isNotEmpty) set.add(value.trim().toLowerCase());
        }

        final normalized = set.toList()..sort();
        final options = ['All', ...normalized];

        return _sheetScaffold(
          context,
          body: Column(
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
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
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
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // نفس الـUI مغلّف لحالات التحميل/الخطأ
  Widget _sheetScaffold(BuildContext context, {required Widget body}) {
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
      child: body,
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
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: kBlue, width: 1.5),
      ),
    );
  }

  static String _titleCase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
}
