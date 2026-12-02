import 'package:flutter/material.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/format_helpers.dart';
import '../ui/shadcn_ui.dart';

const _timezoneOptions = <ShadSelectOption<String>>[
  ShadSelectOption(value: 'America/New_York', label: '(UTC-05:00) Eastern Time', sublabel: 'New York, Toronto'),
  ShadSelectOption(value: 'America/Chicago', label: '(UTC-06:00) Central Time', sublabel: 'Chicago, Dallas'),
  ShadSelectOption(value: 'America/Denver', label: '(UTC-07:00) Mountain Time', sublabel: 'Denver, Phoenix'),
  ShadSelectOption(value: 'America/Los_Angeles', label: '(UTC-08:00) Pacific Time', sublabel: 'Los Angeles, Seattle'),
  ShadSelectOption(value: 'Europe/London', label: '(UTC+00:00) London / GMT', sublabel: 'London, Dublin'),
  ShadSelectOption(value: 'Europe/Paris', label: '(UTC+01:00) Central European Time', sublabel: 'Paris, Berlin'),
  ShadSelectOption(value: 'Asia/Dubai', label: '(UTC+04:00) Gulf Standard Time', sublabel: 'Dubai, Abu Dhabi'),
  ShadSelectOption(value: 'Asia/Kolkata', label: '(UTC+05:30) India Standard Time', sublabel: 'Mumbai, New Delhi'),
  ShadSelectOption(value: 'Asia/Singapore', label: '(UTC+08:00) Singapore Time', sublabel: 'Singapore, Kuala Lumpur'),
  ShadSelectOption(value: 'Asia/Tokyo', label: '(UTC+09:00) Japan Standard Time', sublabel: 'Tokyo, Osaka'),
  ShadSelectOption(value: 'Australia/Sydney', label: '(UTC+10:00) Sydney Time', sublabel: 'Sydney, Melbourne'),
];

class AvailabilityScreen extends StatefulWidget {
  final PortalState state;

  const AvailabilityScreen({super.key, required this.state});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  late TextEditingController _countryCtrl;
  late TextEditingController _noteCtrl;
  late String _currency;
  late String _timezone;
  bool _saving = false;
  bool _justSaved = false;
  late List<DayAvailability> _schedule;
  late List<String> _blockedDates;

  @override
  void initState() {
    super.initState();
    final p = widget.state.profile;
    _countryCtrl = TextEditingController(text: p?.country ?? 'United States');
    _currency = p?.currency ?? widget.state.displayCurrency;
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
    if (_saving) return;
    setState(() {
      _saving = true;
      _justSaved = false;
    });
    try {
      await widget.state.updateProfile({
        'country': _countryCtrl.text.trim(),
        'currency': _currency,
        'timezone': _timezone,
        'timingsNote': _noteCtrl.text.trim(),
        'availability': _schedule.map((e) => e.toJson()).toList(),
        'blockedDates': _blockedDates,
      });
      if (mounted) {
        setState(() {
          _saving = false;
          _justSaved = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Availability & regional settings saved!')),
        );
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _justSaved = false);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final tzValues = _timezoneOptions.map((e) => e.value).toList();
    final dropdownValue = tzValues.contains(_timezone) ? _timezone : tzValues.first;

    return AppPageContainer(
      children: [
        FadeSlideIn(
          index: 0,
          child: ShadCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const ShadIconBox(icon: Icons.public_rounded, color: Color(0xFF2563EB)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Regional & Currency',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                          Text('Country, billing currency, and timezone',
                              style: TextStyle(fontSize: 12, color: s.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: ShadInput(label: 'Country', controller: _countryCtrl)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ShadSelect<String>(
                        label: 'Currency',
                        value: currencyOptions.any((c) => c.value == _currency) ? _currency : 'USD',
                        options: currencyOptions,
                        searchable: true,
                        onChanged: (v) => setState(() => _currency = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ShadSelect<String>(
                  label: 'Operating Timezone',
                  value: dropdownValue,
                  options: _timezoneOptions,
                  searchable: true,
                  onChanged: (v) => setState(() => _timezone = v),
                ),
                const SizedBox(height: 12),
                ShadInput(label: 'General Timings Notice', controller: _noteCtrl),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 1,
          child: ShadCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const ShadIconBox(icon: Icons.schedule_rounded, color: Color(0xFF0D9488)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Weekly Practice Hours',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                          Text('Toggle active days and tap times to edit',
                              style: TextStyle(fontSize: 12, color: s.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _schedule.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      border: i < _schedule.length - 1 ? Border(bottom: BorderSide(color: s.border)) : null,
                    ),
                    child: Row(
                      children: [
                        ShadMiniSwitch(
                          value: _schedule[i].enabled,
                          onChanged: (v) => setState(() {
                            _schedule[i] = _schedule[i].copyWith(enabled: v);
                          }),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _schedule[i].day,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _schedule[i].enabled ? s.textPrimary : s.textMuted,
                            ),
                          ),
                        ),
                        if (_schedule[i].enabled) ...[
                          ShadButton(
                            label: formatDisplayTime(_schedule[i].startTime, widget.state.timeFormat),
                            variant: ShadButtonVariant.outline,
                            compact: true,
                            onPressed: () => _pickTime(i, true),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Text('–', style: TextStyle(fontSize: 12, color: s.textMuted)),
                          ),
                          ShadButton(
                            label: formatDisplayTime(_schedule[i].endTime, widget.state.timeFormat),
                            variant: ShadButtonVariant.outline,
                            compact: true,
                            onPressed: () => _pickTime(i, false),
                          ),
                        ] else
                          const ShadBadge(text: 'Closed'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 2,
          child: ShadCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const ShadIconBox(icon: Icons.event_busy_rounded, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Holidays & Blocked Dates',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                          Text('Days off when no slots can be booked',
                              style: TextStyle(fontSize: 12, color: s.textMuted)),
                        ],
                      ),
                    ),
                    ShadButton(
                      label: 'Block',
                      icon: Icons.add,
                      variant: ShadButtonVariant.outline,
                      compact: true,
                      onPressed: _addBlockedDate,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_blockedDates.isEmpty)
                  Text('No blocked dates configured.', style: TextStyle(fontSize: 12.5, color: s.textMuted))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final d in _blockedDates)
                        GestureDetector(
                          onTap: () => setState(() => _blockedDates.remove(d)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: s.muted,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: s.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(formatDisplayDate(d, widget.state.dateFormat),
                                    style: TextStyle(
                                        fontSize: 12, fontWeight: FontWeight.w500, color: s.textPrimary)),
                                const SizedBox(width: 6),
                                Icon(Icons.close, size: 13, color: s.textMuted),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        ShadButton(
          label: _saving
              ? 'Saving Settings...'
              : (_justSaved ? 'Settings Saved' : 'Save Availability & Settings'),
          icon: _justSaved ? Icons.check_circle_outline : Icons.save_outlined,
          fullWidth: true,
          loading: _saving,
          onPressed: _saving ? null : _saveAll,
        ),
      ],
    );
  }
}
