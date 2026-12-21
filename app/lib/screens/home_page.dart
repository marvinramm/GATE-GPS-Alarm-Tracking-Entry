import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ble/gate_ble.dart';
import '../ble/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Live status, like the main page of the web interface.
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.ble});

  final GateBle ble;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<GateStatus>(
      stream: ble.status,
      initialData: ble.lastStatus,
      builder: (context, snap) {
        final s = snap.data;
        if (s == null) {
          return Center(
            child: Text(
              context.l.waitingForData,
              style: const TextStyle(color: GateColors.dim),
            ),
          );
        }
        return StatusView(status: s, polling: ble.statusPolling);
      },
    );
  }
}

/// Formats seconds as `1 h 02 min` or `5 min 03 s`.
String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  if (h > 0) return '$h h ${m.toString().padLeft(2, '0')} min';
  if (m > 0) return '$m min ${s.toString().padLeft(2, '0')} s';
  return '$s s';
}

Uri mapsGeoUri(double lat, double lon) => Uri.parse(
  'geo:${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}'
  '?q=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}(GATE)',
);

Uri mapsWebUri(double lat, double lon) => Uri.parse(
  'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}',
);

Future<void> openInMaps(double lat, double lon) async {
  try {
    if (await launchUrl(
      mapsGeoUri(lat, lon),
      mode: LaunchMode.externalApplication,
    )) {
      return;
    }
  } catch (_) {
    // No app for geo: links, use the browser.
  }
  await launchUrl(mapsWebUri(lat, lon), mode: LaunchMode.externalApplication);
}

class StatusView extends StatelessWidget {
  const StatusView({super.key, required this.status, this.polling = false});

  final GateStatus status;
  final bool polling;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = status;
    final battColor = switch (s.batteryLevel) {
      BatteryLevel.ok => GateColors.ok,
      BatteryLevel.warn => GateColors.warn,
      BatteryLevel.bad => GateColors.bad,
    };
    final cards = <Widget>[
      if (s.temp != null)
        _ValueCard(
          label: l.cardTemp,
          value: s.temp!.toStringAsFixed(1),
          unit: '°C',
        ),
      if (s.hum != null)
        _ValueCard(
          label: l.cardHum,
          value: s.hum!.toStringAsFixed(0),
          unit: '%',
        ),
      _ValueCard(label: l.cardSats, value: '${s.sats}'),
      _ValueCard(
        key: const Key('battCard'),
        label: l.cardBatt,
        value: s.batt.toStringAsFixed(2),
        unit: 'V',
        color: battColor,
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Pill(
              'IGN ${s.ign ? l.on : l.off}',
              color: s.ign ? GateColors.ok : null,
            ),
            Pill(
              'NET ${s.net ? (s.rssi != 0 ? '${s.rssi} dBm' : l.on) : '--'}',
              color: s.net ? GateColors.ok : null,
            ),
            Pill(
              'GPS ${s.gnss ? (s.fix ? l.gpsFix : l.gpsSearch) : l.off}',
              color: s.fix ? GateColors.ok : (s.gnss ? GateColors.warn : null),
            ),
            Pill(
              'ALARM ${s.alarm ? l.on : l.off}',
              color: s.alarm ? GateColors.bad : null,
            ),
            if (s.gate) Pill(l.pillDoorAuto, color: GateColors.ok),
            if (s.coverageBad) Pill(l.pillCoverageBad, color: GateColors.bad),
            if (s.lowBatt) Pill(l.pillLowBatt, color: GateColors.warn),
            if (s.outbox > 0)
              Pill(l.pillOutbox(s.outbox), color: GateColors.warn),
            if (s.wifi) Pill(l.pillWifi, color: GateColors.accent),
            if (s.busy) Pill(l.pillBusy, color: GateColors.accent),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Column(
            children: [
              Text(
                s.speed.toStringAsFixed(0),
                key: const Key('speed'),
                style: const TextStyle(
                  fontSize: 120,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const Text(
                'km/h',
                style: TextStyle(color: GateColors.dim, fontSize: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final card in cards) SizedBox(width: w, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text(
          s.fix
              ? '${s.lat.toStringAsFixed(5)}, ${s.lon.toStringAsFixed(5)}  '
                    'HDOP ${s.hdop.toStringAsFixed(1)}'
              : (s.gnss ? l.gpsSearching : l.gnssOff),
          key: const Key('coords'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: GateColors.dim,
            fontFamily: 'monospace',
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: OutlinedButton.icon(
            key: const Key('mapsButton'),
            onPressed: s.fix ? () => openInMaps(s.lat, s.lon) : null,
            icon: const Icon(Icons.map_outlined),
            label: Text(l.openInMaps),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          l.statusFooter(formatDuration(s.up), s.boot, s.vib, s.fw),
          textAlign: TextAlign.center,
          style: const TextStyle(color: GateColors.dim, fontSize: 12),
        ),
        if (polling) ...[
          const SizedBox(height: 6),
          Text(
            l.statusPolling,
            textAlign: TextAlign.center,
            style: const TextStyle(color: GateColors.warn, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.color,
  });

  final String label;
  final String value;
  final String? unit;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return LabeledCard(
      label: label,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: color ?? GateColors.fg,
              ),
            ),
            if (unit != null)
              TextSpan(
                text: ' $unit',
                style: const TextStyle(fontSize: 14, color: GateColors.dim),
              ),
          ],
        ),
      ),
    );
  }
}
