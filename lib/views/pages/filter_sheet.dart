import 'package:flutter/material.dart';

class FilterSheet extends StatefulWidget {
  final String nameQuery;
  final String? species;
  final String? gender;
  final List<String> availableSpecies;
  final VoidCallback onClear;
  final void Function(String name, String? species, String? gender) onApply;

  const FilterSheet({
    super.key,
    required this.nameQuery,
    required this.species,
    required this.gender,
    required this.availableSpecies,
    required this.onClear,
    required this.onApply,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final TextEditingController _nameCtrl = TextEditingController(text: widget.nameQuery);
  String? _tempSpecies;
  String? _tempGender;

  @override
  void initState() {
    super.initState();
    _tempSpecies = widget.species;
    _tempGender = widget.gender;
  }

  @override
  Widget build(BuildContext context) {
    final speciesOptions = ['All', ...widget.availableSpecies];
    const genderOptions = ['All', 'Male', 'Female', 'Unknown'];

    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(999)),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Filter pets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),

          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Search by name',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: _tempSpecies ?? 'All',
            items: speciesOptions.map((s) => DropdownMenuItem(value: s == 'All' ? 'All' : s, child: Text(s))).toList(),
            onChanged: (v) => _tempSpecies = (v == null || v == 'All') ? null : v,
            decoration: const InputDecoration(labelText: 'Species', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: _tempGender ?? 'All',
            items: genderOptions.map((g) => DropdownMenuItem(value: g == 'All' ? 'All' : g, child: Text(g))).toList(),
            onChanged: (v) => _tempGender = (v == null || v == 'All') ? null : v,
            decoration: const InputDecoration(labelText: 'Gender', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              TextButton(onPressed: widget.onClear, child: const Text('Clear')),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => widget.onApply(_nameCtrl.text.trim(), _tempSpecies, _tempGender),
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
