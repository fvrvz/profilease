import 'package:flutter/material.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';

const _timezoneOptions = <(String, String)>[
  ('America/New_York', '(UTC-05:00) Eastern Time (US & Canada)'),
  ('America/Chicago', '(UTC-06:00) Central Time (US & Canada)'),
  ('America/Denver', '(UTC-07:00) Mountain Time (US & Canada)'),
  ('America/Los_Angeles', '(UTC-08:00) Pacific Time (US & Canada)'),
  ('Europe/London', '(UTC+00:00) London / GMT'),
  ('Europe/Paris', '(UTC+01:00) Central European Time'),
  ('Asia/Dubai', '(UTC+04:00) Dubai / Gulf Standard Time'),
  ('Asia/Kolkata', '(UTC+05:30) India Standard Time'),
  ('Asia/Singapore', '(UTC+08:00) Singapore Time'),
  ('Asia/Tokyo', '(UTC+09:00) Tokyo / Japan Time'),
  ('Australia/Sydney', '(UTC+10:00) Sydney Time'),
];

class AvailabilityScreen extends StatefulWidget {
  final PortalState state;

  const AvailabilityScreen({super.key, required this.state});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  late TextEditingController _countryCtrl;
  late TextEditingController _currencyCtrl;
  late TextEditingController _noteCtrl;
  late String _timezone;
  late List<DayAvailability> _schedule;
  late List<String> _blockedDates;

  @override
  void initState() {
    super.initState();
    final p = widget.state.profile;
    _countryCtrl = TextEditingController(text: p?.country ?? 'United States');
    _currencyCtrl = TextEditingController(text: p?.currency ?? 'USD');
    _noteCtrl = TextEditingController(text: p?.timingsNote ?? '');
    _timezone = p?.timezone ?? 'America/New_York';
    _schedule = (p?.availability.isNotEmpty ?? false)
        ? [...p!.availability]
        : const [
            DayAvailability(day: 'Monday', enabled: true, startTime: '09:00', endTime: '17:00'),
            DayAvailability(day: 'Tuesday', enabled: true, startTime: '09:00', endTime: '17:00'),
            DayAvailability(day: 'Wednesday', enabled: true, startTime: '09:00', endTime: '17:00'),
            DayAvailability(day: 'Thursday', enabled: true, startTime: '09:00', endTime: '17:00'),
            DayAvailability(day: 'Friday', enabled: true, startTime: '09:00', endTime: '17:00'),
            DayAvailability(day: 'Saturday', enabled: false, startTime: '10:00', endTime: '14:00'),
            DayAvailability(day: 'Sunday', enabled: false, startTime: '10:00', endTime: '14:00'),
          ];
    _blockedDates = [...(p?.blockedDates ?? const <String>[])];
  }

  @override
  void dispose() {
    _countryCtrl.dispose();
    _currencyCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime(int index, bool isStart) async {
    final current = isStart ? _schedule[index].startTime : _schedule[index].endTime;
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _schedule[index] = isStart
          ? _schedule[index].copyWith(startTime: formatted)
          : _schedule[index].copyWith(endTime: formatted);
    });
  }

  Future<void> _addBlockedDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    final iso =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    if (!_blockedDates.contains(iso)) {
      setState(() => _blockedDates = [..._blockedDates, iso]..sort());
    }
  }

  Future<void> _saveAll() async {
    try {
      await widget.state.updateProfile({
        'country': _countryCtrl.text.trim(),
        'currency': _currencyCtrl.text.trim().toUpperCase(),
        'timezone': _timezone,
        'timingsNote': _noteCtrl.text.trim(),
        'availability': _schedule.map((e) => e.toJson()).toList(),
        'blockedDates': _blockedDates,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Availability & regional settings saved!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tzValues = _timezoneOptions.map((e) => e.$1).toList();
    final dropdownValue = tzValues.contains(_timezone) ? _timezone : tzValues.first;

    return AppPageContainer(
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Regional & Currency', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _countryCtrl,
                        decoration: const InputDecoration(labelText: 'Country'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _currencyCtrl,
                        decoration: const InputDecoration(labelText: 'Currency (USD, INR...)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: dropdownValue,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Operating Timezone'),
                  items: [
                    for (final tz in _timezoneOptions)
                      DropdownMenuItem(value: tz.$1, child: Text(tz.$2, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _timezone = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(labelText: 'General Timings Notice'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Weekly Hours', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                for (var i = 0; i < _schedule.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _schedule[i].enabled,
                          onChanged: (v) => setState(() {
                            _schedule[i] = _schedule[i].copyWith(enabled: v ?? false);
                          }),
                        ),
                        Expanded(
                          child: Text(
                            _schedule[i].day,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _schedule[i].enabled ? null : cs.outline,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _schedule[i].enabled ? () => _pickTime(i, true) : null,
                          child: Text(_schedule[i].startTime),
                        ),
                        const Text('–'),
                        TextButton(
                          onPressed: _schedule[i].enabled ? () => _pickTime(i, false) : null,
                          child: Text(_schedule[i].endTime),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Holidays & Blocked Dates', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    TextButton.icon(
                      onPressed: _addBlockedDate,
                      icon: const Icon(Icons.add),
                      label: const Text('Block Date'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_blockedDates.isEmpty)
                  Text('No blocked dates configured.', style: TextStyle(color: cs.onSurfaceVariant))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final d in _blockedDates)
                        Chip(
                          label: Text(d),
                          onDeleted: () => setState(() => _blockedDates.remove(d)),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: widget.state.isBusy ? null : _saveAll,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Save Availability & Settings'),
        ),
      ],
    );
  }
}
