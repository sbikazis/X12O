import 'package:flutter/material.dart';
import '../app.dart';
import '../accessibility_preferences.dart';
import '../l10n/translations.dart';

class AccessibilitySettingsScreen extends StatefulWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  State<AccessibilitySettingsScreen> createState() =>
      _AccessibilitySettingsScreenState();
}

class _AccessibilitySettingsScreenState
    extends State<AccessibilitySettingsScreen> {
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(
            x12oText(context, 'ACCESSIBILITY & DISPLAY'),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _section(
              icon: Icons.text_fields_rounded,
              title: x12oText(context, 'TEXT SIZE'),
              subtitle: x12oText(
                context,
                'Adjust interface text without changing the game board geometry.',
              ),
              child: ValueListenableBuilder<double>(
                valueListenable: X12OAccessibilityPreferences.textScale,
                builder: (context, value, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('A', style: TextStyle(fontSize: 13)),
                        const Spacer(),
                        Text(
                          '${(value * 100).round()}%',
                          style: const TextStyle(
                            color: Palette.cyan,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        const Text('A', style: TextStyle(fontSize: 22)),
                      ],
                    ),
                    Slider(
                      value: value,
                      min: 0.9,
                      max: 1.3,
                      divisions: 8,
                      label: '${(value * 100).round()}%',
                      onChanged: (next) =>
                          X12OAccessibilityPreferences.setTextScale(next),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            ValueListenableBuilder<bool>(
              valueListenable: X12OAccessibilityPreferences.reduceMotion,
              builder: (context, enabled, _) => _section(
                icon: Icons.motion_photos_off_rounded,
                title: x12oText(context, 'REDUCE MOTION'),
                subtitle: x12oText(
                  context,
                  'Reduce non-essential interface animation and transitions.',
                ),
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: enabled,
                  activeColor: Palette.lime,
                  title: Text(x12oText(context, 'REDUCED MOTION')),
                  onChanged: X12OAccessibilityPreferences.setReduceMotion,
                ),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                await X12OAccessibilityPreferences.setTextScale(1.0);
                await X12OAccessibilityPreferences.setReduceMotion(false);
              },
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(x12oText(context, 'RESET DISPLAY SETTINGS')),
            ),
            const SizedBox(height: 20),
            Text(
              x12oText(
                context,
                'These preferences are saved privately on this device.',
              ),
              style: const TextStyle(color: Palette.muted, fontSize: 11),
            ),
          ],
        ),
      );

  Widget _section({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Palette.panel,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Palette.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Palette.cyan, size: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: Palette.muted,
                fontSize: 10,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );
}
