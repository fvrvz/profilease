import 'package:flutter/material.dart';
import 'shad_theme.dart';

class ShadSelectOption<T> {
  final T value;
  final String label;
  final String? sublabel;

  const ShadSelectOption({required this.value, required this.label, this.sublabel});
}

class ShadSelect<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<ShadSelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final bool searchable;

  const ShadSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.searchable = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final current = options.where((o) => o.value == value).firstOrNull ?? options.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: s.textPrimary)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => _openPicker(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: s.isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: s.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    current.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, color: s.textPrimary),
                  ),
                ),
                Icon(Icons.unfold_more_rounded, size: 17, color: s.textMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    final s = ShadThemeData.of(context);
    String query = '';
    final picked = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: s.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filtered = query.isEmpty
              ? options
              : options
                  .where((o) =>
                      o.label.toLowerCase().contains(query.toLowerCase()) ||
                      (o.sublabel?.toLowerCase().contains(query.toLowerCase()) ?? false))
                  .toList();
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.65),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(color: s.border, borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: s.textPrimary)),
                    if (searchable) ...[
                      const SizedBox(height: 10),
                      TextField(
                        autofocus: false,
                        onChanged: (v) => setSheetState(() => query = v),
                        decoration: InputDecoration(
                          hintText: 'Search...',
                          prefixIcon: Icon(Icons.search, size: 18, color: s.textMuted),
                          isDense: true,
                          filled: true,
                          fillColor: s.bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: s.border),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (ctx, idx) => Divider(height: 1, color: s.border),
                        itemBuilder: (ctx, idx) {
                          final opt = filtered[idx];
                          final isSel = opt.value == value;
                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            title: Text(
                              opt.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel ? s.accent : s.textPrimary,
                              ),
                            ),
                            subtitle: opt.sublabel != null
                                ? Text(opt.sublabel!, style: TextStyle(fontSize: 11.5, color: s.textMuted))
                                : null,
                            trailing: isSel ? Icon(Icons.check_rounded, size: 18, color: s.accent) : null,
                            onTap: () => Navigator.pop(ctx, opt.value),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (picked != null) onChanged(picked);
  }
}
