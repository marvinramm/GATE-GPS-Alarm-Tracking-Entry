import 'package:material_ui/material_ui.dart';

import '../ble/device_store.dart';
import '../theme.dart';
import 'common.dart';

/// Languages of the app, each shown in its own name.
const appLanguages = <(String, String)>[
  ('en', 'English'),
  ('de', 'Deutsch'),
  ('fr', 'Français'),
  ('es', 'Español'),
  ('it', 'Italiano'),
  ('nl', 'Nederlands'),
  ('pl', 'Polski'),
];

/// App language picked by the user, null follows the system. App local, it
/// does not need a connected GATE.
class LanguageController extends ValueNotifier<String?> {
  LanguageController(this.store) : super(null);

  final DeviceStore store;

  Future<void> load() async {
    value = await store.language();
  }

  Future<void> set(String? code) async {
    value = code;
    await store.setLanguage(code);
  }
}

/// Makes the [LanguageController] reachable from every screen.
class LanguageScope extends InheritedNotifier<LanguageController> {
  const LanguageScope({
    super.key,
    required LanguageController controller,
    required super.child,
  }) : super(notifier: controller);

  static LanguageController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.notifier;
}

/// App bar button that opens the language picker.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = LanguageScope.maybeOf(context);
    if (c == null) return const SizedBox.shrink();
    return IconButton(
      key: const Key('languageButton'),
      tooltip: context.l.appLanguage,
      icon: const Icon(Icons.translate),
      onPressed: () => showLanguagePicker(context, c),
    );
  }
}

Future<void> showLanguagePicker(
  BuildContext context,
  LanguageController c,
) async {
  final l = context.l;
  final options = <(String?, String)>[
    (null, l.languageSystem),
    ...appLanguages,
  ];
  final picked = await showDialog<(String?,)>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l.appLanguage),
      children: [
        for (final (code, name) in options)
          ListTile(
            key: Key('language_${code ?? 'system'}'),
            title: Text(name),
            trailing: c.value == code
                ? const Icon(Icons.check, color: GateColors.accent)
                : null,
            onTap: () => Navigator.of(ctx).pop((code,)),
          ),
      ],
    ),
  );
  if (picked != null) await c.set(picked.$1);
}
