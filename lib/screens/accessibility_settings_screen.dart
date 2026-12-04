import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../app.dart';
import '../accessibility_preferences.dart';
import '../l10n/translations.dart';

class AccessibilitySettingsScreen extends StatelessWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(
            x12oText(context, 'ACCESSIBILITY & DISPLAY'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.2),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _section(
              context,
              icon: Icons.text_fields_rounded,
              title: x12oText(context, 'TEXT SIZE'),
              subtitle: x12oText(context, 'Adjust interface text without changing the game board geometry.'),
              child: ValueListenableBuilder<double>(
                valueListenable: X12OAccessibilityPreferences.textScale,
                builder: (context, value, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Text('A', style: TextStyle(fontSize: 13)),
                      const Spacer(),
                      Text('${(value * 100).round()}%', style: const TextStyle(color: Palette.cyan, fontWeight: FontWeight.w900)),
                      const Spacer(),
                      const Text('A', style: TextStyle(fontSize: 22)),
                    ]),
                    Slider(
                      value: value,
                      min: 0.9,
                      max: 1.3,
                      divisions: 8,
                      label: '${(value * 100).round()}%',
                      onChanged: X12OAccessibilityPreferences.setTextScale,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _toggle(
              icon: Icons.contrast_rounded,
              title: x12oText(context, 'HIGH CONTRAST'),
              subtitle: x12oText(context, 'Strengthen interface contrast and system component boundaries.'),
              value: X12OAccessibilityPreferences.highContrast,
              onChanged: X12OAccessibilityPreferences.setHighContrast,
            ),
            const SizedBox(height: 12),
            _toggle(
              icon: Icons.motion_photos_off_rounded,
              title: x12oText(context, 'REDUCED MOTION'),
              subtitle: x12oText(context, 'Reduce non-essential interface animation and transitions.'),
              value: X12OAccessibilityPreferences.reduceMotion,
              onChanged: X12OAccessibilityPreferences.setReduceMotion,
            ),
            const SizedBox(height: 12),
            _toggle(
              icon: Icons.volume_up_rounded,
              title: x12oText(context, 'INTERFACE SOUNDS'),
              subtitle: x12oText(context, 'Allow short system click sounds for supported interactions.'),
              value: X12OAccessibilityPreferences.soundEnabled,
              onChanged: X12OAccessibilityPreferences.setSoundEnabled,
            ),
            const SizedBox(height: 12),
            _toggle(
              icon: Icons.vibration_rounded,
              title: x12oText(context, 'HAPTIC FEEDBACK'),
              subtitle: x12oText(context, 'Allow subtle touch feedback where the game invokes it.'),
              value: X12OAccessibilityPreferences.hapticsEnabled,
              onChanged: X12OAccessibilityPreferences.setHapticsEnabled,
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: X12OAccessibilityPreferences.reset,
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(x12oText(context, 'RESET ACCESSIBILITY SETTINGS')),
            ),
            const SizedBox(height: 20),
            Semantics(
              readOnly: true,
              child: Text(
                x12oText(context, 'Preferences are saved privately on this device. Screen-reader support also uses the semantic labels provided by Flutter controls.'),
                style: const TextStyle(color: Palette.muted, fontSize: 11, height: 1.5),
              ),
            ),
          ],
        ),
      );

  Widget _toggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required ValueListenable<bool> value,
    required ValueChanged<bool> onChanged,
  }) => ValueListenableBuilder<bool>(
        valueListenable: value,
        builder: (context, enabled, _) => _section(
          context,
          icon: icon,
          title: title,
          subtitle: subtitle,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  enabled ? x12oText(context, 'ON') : x12oText(context, 'OFF'),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              Semantics(
                label: title,
                child: Switch.adaptive(
                  value: enabled,
                  activeColor: Palette.lime,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _section(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) => Semantics(
        container: true,
        explicitChildNodes: true,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Palette.panel,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Palette.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, color: Palette.cyan, size: 20),
                const SizedBox(width: 9),
                Expanded(child: Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1))),
              ]),
              const SizedBox(height: 8),
              Text(subtitle, style: const TextStyle(color: Palette.muted, fontSize: 11, height: 1.5)),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      );
}
