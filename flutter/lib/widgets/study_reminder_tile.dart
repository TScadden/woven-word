import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Optional device-wide daily study reminder. No personal data leaves the phone.
class StudyReminderTile extends StatefulWidget {
  const StudyReminderTile({super.key, this.channel = const MethodChannel('abide/study_reminders')});
  final MethodChannel channel;

  @override
  State<StudyReminderTile> createState() => _StudyReminderTileState();
}

class _StudyReminderTileState extends State<StudyReminderTile>
    with WidgetsBindingObserver {
  bool _enabled = false, _allowed = false, _busy = true, _unavailable = false;
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_android) {
      _read();
    } else {
      _busy = false;
      _unavailable = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _android && !_busy) _read();
  }

  void _apply(Map<Object?, Object?>? result) {
    if (result == null) throw StateError('Missing reminder status');
    final hour = result['hour'];
    final minute = result['minute'];
    if (hour is! int || minute is! int || hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw StateError('Invalid reminder time');
    }
    if (!mounted) return;
    setState(() {
      _enabled = result['enabled'] == true;
      _allowed = result['allowed'] == true;
      _time = TimeOfDay(hour: hour, minute: minute);
      _unavailable = false;
      _busy = false;
    });
  }

  Future<void> _read() async {
    try {
      _apply(await widget.channel.invokeMapMethod<Object?, Object?>('status'));
    } catch (_) {
      if (mounted) setState(() { _busy = false; _unavailable = true; });
    }
  }

  Future<void> _write(bool enabled, [TimeOfDay? time]) async {
    if (!_android || _busy || _unavailable) return;
    setState(() => _busy = true);
    final selected = time ?? _time;
    try {
      _apply(await widget.channel.invokeMapMethod<Object?, Object?>(
        enabled ? 'enable' : 'disable', enabled ? {'hour': selected.hour, 'minute': selected.minute} : null));
      if (mounted && enabled && !_allowed) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Allow Abide notifications in Android settings to receive reminders.')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not update your study reminder. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_android) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(top: 20, bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: theme.colorScheme.surfaceContainerHigh,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [BoxShadow(color: theme.colorScheme.shadow.withValues(alpha: .24), offset: const Offset(0,4))]),
      child: Material(color: Colors.transparent, borderRadius: BorderRadius.circular(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SwitchListTile(
          key: const ValueKey('study-reminder-toggle'),
          title: const Text('Daily study reminder', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(_unavailable ? 'Reminders unavailable on this device' :
            _enabled && !_allowed ? 'Notifications blocked in Android settings' : 'Optional · stays on this device'),
          secondary: Icon(Icons.notifications_active_rounded, color: accent),
          value: _enabled && _allowed,
          onChanged: _busy || _unavailable ? null : (value) => _write(value),
        ),
        if (_enabled && _allowed)
          ListTile(
            key: const ValueKey('study-reminder-time'),
            leading: Icon(Icons.schedule_rounded, color: accent),
            title: Text(_time.format(context)),
            subtitle: const Text('Android may deliver a little later to save battery.'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _busy ? null : () async {
              final value = await showTimePicker(context: context, initialTime: _time);
              if (mounted && value != null) await _write(true, value);
            },
          ),
        if (_enabled && !_allowed)
          TextButton(onPressed: _busy ? null : () => _write(false), child: const Text('Turn reminder off')),
      ])),
    );
  }
}
