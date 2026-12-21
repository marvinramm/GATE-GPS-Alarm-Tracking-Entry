import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ble/gate_ble.dart';
import '../ble/settings.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Form for all SETTINGS keys.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.ble,
    required this.online,
    required this.active,
  });

  final GateBle ble;
  final bool online;

  /// Tab is visible: reload when it becomes visible and nothing is edited.
  final bool active;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class SettingLabel {
  const SettingLabel(this.title, this.help);
  final String title;
  final String help;
}

SettingLabel settingLabel(AppLocalizations l, String key) => switch (key) {
  'admin' => SettingLabel(l.setAdmin, l.setAdminHelp),
  'pin' => SettingLabel(l.setPin, l.setPinHelp),
  'ssid' => SettingLabel(l.setSsid, l.setSsidHelp),
  'wpass' => SettingLabel(l.setWpass, l.setWpassHelp),
  'blepin' => SettingLabel(l.setBlepin, l.setBlepinHelp),
  'vibev' => SettingLabel(l.setVibev, l.setVibevHelp),
  'entry' => SettingLabel(l.setEntry, l.setEntryHelp),
  'armdel' => SettingLabel(l.setArmdel, l.setArmdelHelp),
  'asms' => SettingLabel(l.setAsms, l.setAsmsHelp),
  'aquiet' => SettingLabel(l.setAquiet, l.setAquietHelp),
  'check' => SettingLabel(l.setCheck, l.setCheckHelp),
  'covretry' => SettingLabel(l.setCovretry, l.setCovretryHelp),
  'battlo' => SettingLabel(l.setBattlo, l.setBattloHelp),
  'battcr' => SettingLabel(l.setBattcr, l.setBattcrHelp),
  'gauto' => SettingLabel(l.setGauto, l.setGautoHelp),
  'wifiign' => SettingLabel(l.setWifiign, l.setWifiignHelp),
  _ => SettingLabel(key, ''),
};

String settingErrorText(AppLocalizations l, SettingError e) => switch (e) {
  SettingError.required => l.errRequired,
  SettingError.length => l.errLength,
  SettingError.digits => l.errDigits,
  SettingError.exactDigits => l.errExactDigits,
  SettingError.pinDigits => l.errPinDigits,
  SettingError.range => l.errRange,
  SettingError.number => l.errNumber,
  SettingError.critAboveLow => l.errCritAboveLow,
};

const _groups = <(String, List<String>)>[
  ('phone', ['admin', 'pin']),
  ('alarm', ['vibev', 'entry', 'armdel', 'asms', 'aquiet']),
  ('parking', ['check', 'covretry']),
  ('battery', ['battlo', 'battcr']),
  ('door', ['gauto']),
  ('wifi', ['ssid', 'wpass', 'wifiign']),
  ('ble', ['blepin']),
];

class _SettingsPageState extends State<SettingsPage> {
  GateSettings? _settings;
  final _ctrl = <String, TextEditingController>{};
  final _bools = <String, bool>{};
  Map<String, SettingError> _errors = {};
  bool _loading = false;
  bool _saving = false;
  bool _dirty = false;
  bool _showPw = false;
  String? _loadError;
  String? _result;
  bool _resultOk = true;

  @override
  void initState() {
    super.initState();
    if (widget.online) unawaited(_load());
  }

  @override
  void didUpdateWidget(SettingsPage old) {
    super.didUpdateWidget(old);
    final becameActive = widget.active && !old.active;
    final cameOnline = widget.online && !old.online;
    if ((becameActive || cameOnline) && widget.online && !_dirty && !_loading) {
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final s = await widget.ble.readSettings();
      if (!mounted) return;
      final form = s.toForm();
      setState(() {
        _settings = s;
        for (final spec in s.specs) {
          if (spec.type == SettingType.boolean) {
            _bools[spec.key] = form[spec.key] == 'true';
          } else {
            (_ctrl[spec.key] ??= TextEditingController()).text =
                form[spec.key] ?? '';
          }
        }
        _errors = {};
        _dirty = false;
      });
    } on GateBleException catch (e) {
      if (mounted) {
        setState(() => _loadError = linkErrorText(context, e.error));
      }
    } catch (e) {
      if (mounted) setState(() => _loadError = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, String> _form() => {
    for (final e in _ctrl.entries) e.key: e.value.text,
    for (final e in _bools.entries) e.key: e.value.toString(),
  };

  Future<void> _save() async {
    final l = context.l;
    final s = _settings;
    if (s == null) return;
    final form = _form();
    final errors = GateSettings.validateForm(form);
    setState(() => _errors = errors);
    if (errors.isNotEmpty) {
      showMessage(context, l.settingsInvalid, error: true);
      return;
    }
    final changes = s.changes(form);
    if (changes.isEmpty) {
      showMessage(context, l.settingsNoChanges);
      setState(() => _dirty = false);
      return;
    }
    setState(() {
      _saving = true;
      _result = null;
    });
    try {
      final r = await widget.ble.writeSettings(changes);
      if (!mounted) return;
      var text = r.msg.isEmpty ? (r.ok ? 'ok' : 'error') : r.msg;
      if (r.ok && changes.containsKey('blepin')) {
        text = '$text. ${l.blepinRestartNote}';
      }
      setState(() {
        _result = l.settingsResult(text);
        _resultOk = r.ok;
      });
      showMessage(context, _result!, error: !r.ok);
      if (r.ok) {
        _dirty = false;
        await _load();
      }
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _result = l.errNoAnswer('SETTINGS');
        _resultOk = false;
      });
      showMessage(context, _result!, error: true);
    } on GateBleException catch (e) {
      if (!mounted) return;
      setState(() {
        _result = linkErrorText(context, e.error);
        _resultOk = false;
      });
      showMessage(context, _result!, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _groupTitle(AppLocalizations l, String g) => switch (g) {
    'phone' => l.groupPhone,
    'alarm' => l.groupAlarm,
    'parking' => l.groupParking,
    'battery' => l.groupBattery,
    'door' => l.groupDoor,
    'wifi' => l.groupWifi,
    _ => l.groupBle,
  };

  Widget _field(AppLocalizations l, SettingSpec spec) {
    final label = settingLabel(l, spec.key);
    if (spec.type == SettingType.boolean) {
      return SwitchListTile(
        key: Key('set_${spec.key}'),
        contentPadding: EdgeInsets.zero,
        title: Text(label.title),
        subtitle: Text(
          label.help,
          style: const TextStyle(color: GateColors.dim),
        ),
        value: _bools[spec.key] ?? false,
        onChanged: widget.online
            ? (v) => setState(() {
                _bools[spec.key] = v;
                _dirty = true;
              })
            : null,
      );
    }
    final err = _errors[spec.key];
    final numeric =
        spec.type == SettingType.integer ||
        spec.type == SettingType.decimal ||
        spec.type == SettingType.digits;
    final isPw = spec.type == SettingType.password;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: Key('set_${spec.key}'),
        controller: _ctrl[spec.key],
        enabled: widget.online,
        obscureText: isPw && !_showPw,
        keyboardType: spec.key == 'admin'
            ? TextInputType.phone
            : (numeric
                  ? TextInputType.numberWithOptions(
                      decimal: spec.type == SettingType.decimal,
                    )
                  : TextInputType.text),
        inputFormatters: [
          if (spec.type == SettingType.digits)
            FilteringTextInputFormatter.digitsOnly,
          if (spec.type == SettingType.integer)
            FilteringTextInputFormatter.digitsOnly,
          if (spec.maxLen != null)
            LengthLimitingTextInputFormatter(spec.maxLen),
        ],
        onChanged: (_) {
          if (!_dirty || _errors.containsKey(spec.key)) {
            setState(() {
              _dirty = true;
              _errors = Map.of(_errors)..remove(spec.key);
            });
          }
        },
        decoration: InputDecoration(
          labelText: label.title,
          helperText: label.help,
          helperMaxLines: 3,
          errorText: err == null ? null : settingErrorText(l, err),
          suffixIcon: isPw
              ? IconButton(
                  icon: Icon(_showPw ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _showPw = !_showPw),
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = _settings;
    if (s == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_loading) const CircularProgressIndicator(),
              if (_loadError != null) ...[
                Text(
                  l.settingsLoadFailed(_loadError!),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: GateColors.bad),
                ),
                const SizedBox(height: 12),
              ],
              if (!_loading)
                OutlinedButton.icon(
                  onPressed: widget.online ? _load : null,
                  icon: const Icon(Icons.refresh),
                  label: Text(l.reload),
                ),
            ],
          ),
        ),
      );
    }
    final present = {for (final sp in s.specs) sp.key: sp};
    return Column(
      children: [
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              for (final (g, keys) in _groups)
                if (keys.any(present.containsKey)) ...[
                  SectionTitle(_groupTitle(l, g)),
                  for (final k in keys)
                    if (present[k] != null) _field(l, present[k]!),
                ],
              if (_result != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _result!,
                    key: const Key('settingsResult'),
                    style: TextStyle(
                      color: _resultOk ? GateColors.ok : GateColors.bad,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                l.blepinNote,
                style: const TextStyle(color: GateColors.dim, fontSize: 12),
              ),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: GateColors.bg,
            border: Border(top: BorderSide(color: GateColors.line)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: widget.online && !_loading && !_saving
                    ? _load
                    : null,
                icon: const Icon(Icons.refresh),
                label: Text(l.reload),
              ),
              const Spacer(),
              FilledButton.icon(
                key: const Key('settingsSave'),
                onPressed: widget.online && !_saving ? _save : null,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(l.save),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
