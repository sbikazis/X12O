import 'package:flutter/material.dart';

import '../app.dart';
import '../game/nexus/nexus_types.dart';
import '../game/nexus/nexus_ai.dart';
import '../game/nexus/nexus_clock.dart';
import 'nexus_match_screen.dart';
import 'nexus_tutorial_screen.dart';

class NexusForceSelectionScreen extends StatefulWidget {
  const NexusForceSelectionScreen({super.key, this.vsAi = false});
  final bool vsAi;

  @override
  State<NexusForceSelectionScreen> createState() =>
      _NexusForceSelectionScreenState();
}

class _NexusForceSelectionScreenState extends State<NexusForceSelectionScreen> {
  NexusMatchFormat _format = NexusMatchFormat.standardNexus;
  NexusAiDifficulty _aiDifficulty = NexusAiDifficulty.strategist;
  NexusAiPersona _aiPersona = NexusAiPersona.balanced;
  final Set<NexusForce> _alpha = {};
  final Set<NexusForce> _beta = {};
  NexusPlayer _selecting = NexusPlayer.alpha;

  static const _details = <NexusForce, String>{
    NexusForce.voidForce: 'Displace an adjacent enemy node and fracture its position.',
    NexusForce.tide: 'Reconnect a stranded node to your living network.',
    NexusForce.nova: 'Overcharge a connected node with a punishing shield.',
    NexusForce.life: 'Restore a node destroyed in the opponent’s last turn.',
    NexusForce.chaos: 'Suppress an enemy Relay and break its scoring hold.',
    NexusForce.chronos: 'Echo your previous move and reclaim the former cell.',
  };

  Set<NexusForce> get _current =>
      _selecting == NexusPlayer.alpha ? _alpha : _beta;

  bool get _canContinue {
    if (widget.vsAi) return _alpha.length == 2;
    return _selecting == NexusPlayer.alpha
        ? _alpha.length == 2
        : _beta.length == 2;
  }

  void _toggle(NexusForce force) {
    setState(() {
      if (_current.contains(force)) {
        _current.remove(force);
      } else if (_current.length < 2) {
        _current.add(force);
      }
    });
  }

  void _continue() {
    if (_alpha.length != 2) return;
    if (!widget.vsAi && _selecting == NexusPlayer.alpha) {
      setState(() => _selecting = NexusPlayer.beta);
      return;
    }
    if (!widget.vsAi && _beta.length != 2) return;
    final selected = <NexusPlayer, Set<NexusForce>>{
      NexusPlayer.alpha: Set.unmodifiable(_alpha),
      NexusPlayer.beta: Set.unmodifiable(
        widget.vsAi ? {NexusForce.nova, NexusForce.life} : _beta,
      ),
    };
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => NexusMatchScreen(
        vsAi: widget.vsAi,
        selectedForces: selected,
        format: _format,
        aiDifficulty: _aiDifficulty,
        aiPersona: _aiPersona,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isAlpha = _selecting == NexusPlayer.alpha;
    return Scaffold(
      backgroundColor: Palette.ink,
      appBar: AppBar(
        title: const Text('CHOOSE YOUR FORCES',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const NexusTutorialScreen(),
            )),
            icon: const Icon(Icons.school_outlined, size: 16),
            label: const Text('HOW TO PLAY', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isAlpha ? 'ALPHA · SELECT TWO FORCES' : 'BETA · SELECT TWO FORCES',
                    style: TextStyle(color: isAlpha ? Palette.cyan : Palette.coral,
                      fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const SizedBox(height: 7),
                  const Text('Build your cosmic strategy.',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  Text('Choose exactly two distinct forces. Their abilities can each be used once per round.',
                    style: TextStyle(color: Palette.muted, fontSize: 11, height: 1.5)),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<NexusMatchFormat>(
                    isExpanded: true,
                    value: _format,
                    dropdownColor: Palette.panel,
                    decoration: const InputDecoration(
                      labelText: 'MATCH FORMAT',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: NexusMatchFormat.quickRift, child: Text('QUICK RIFT · 1 × 5 MIN')),
                      DropdownMenuItem(value: NexusMatchFormat.standardNexus, child: Text('STANDARD · 3 × 3 MIN')),
                      DropdownMenuItem(value: NexusMatchFormat.championsRift, child: Text('CHAMPION · 3 × 5 MIN')),
                      DropdownMenuItem(value: NexusMatchFormat.endlessConvergence, child: Text('ENDLESS · 5 MIN BANK')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _format = value);
                    },
                  ),
                  if (widget.vsAi) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<NexusAiDifficulty>(
                      isExpanded: true,
                      value: _aiDifficulty,
                      dropdownColor: Palette.panel,
                      decoration: const InputDecoration(
                        labelText: 'AI STRENGTH',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: NexusAiDifficulty.values.map((level) =>
                        DropdownMenuItem(
                          value: level,
                          child: Text(level.label),
                        ),
                      ).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _aiDifficulty = value);
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<NexusAiPersona>(
                      isExpanded: true,
                      value: _aiPersona,
                      dropdownColor: Palette.panel,
                      decoration: const InputDecoration(
                        labelText: 'AI STRATEGY',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: NexusAiPersona.values.map((persona) =>
                        DropdownMenuItem(
                          value: persona,
                          child: Text(persona.label),
                        ),
                      ).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _aiPersona = value);
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(children: [
                    for (var i = 0; i < 2; i++) ...[
                      Container(
                        width: 35, height: 5,
                        decoration: BoxDecoration(
                          color: (i == 0 ? _alpha.length == 2 : _beta.length == 2)
                              ? Palette.lime : Palette.line,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      if (i == 0) const SizedBox(width: 6),
                    ],
                    const Spacer(),
                    Text('${_current.length} / 2 SELECTED',
                      style: const TextStyle(color: Palette.gold, fontSize: 9, fontWeight: FontWeight.w900)),
                  ]),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                itemCount: NexusForce.values.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: .98,
                ),
                itemBuilder: (context, index) {
                  final force = NexusForce.values[index];
                  final selected = _current.contains(force);
                  final color = _color(force);
                  return Material(
                    color: Palette.panel,
                    borderRadius: BorderRadius.circular(17),
                    child: InkWell(
                      onTap: () => _toggle(force),
                      borderRadius: BorderRadius.circular(17),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: selected ? color : Palette.line,
                            width: selected ? 1.8 : 1,
                          ),
                          boxShadow: selected
                              ? [BoxShadow(color: color.withValues(alpha: .10), blurRadius: 16)]
                              : null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(_icon(force), color: color, size: 21),
                              const Spacer(),
                              if (selected) Icon(Icons.check_circle_rounded, color: color, size: 17),
                            ]),
                            const Spacer(),
                            Text(force.title,
                              style: TextStyle(color: color, fontSize: 13,
                                fontWeight: FontWeight.w900, letterSpacing: 1)),
                            const SizedBox(height: 3),
                            Text(force.abilityName,
                              style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 5),
                            Text(_details[force]!,
                              maxLines: 3, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Palette.muted, fontSize: 9, height: 1.35)),
                            const SizedBox(height: 5),
                            Text('${force.energyCost} ENERGY · 1 AP',
                              style: const TextStyle(color: Palette.gold, fontSize: 8, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _canContinue ? _continue : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.lime,
                    foregroundColor: Palette.ink,
                    disabledBackgroundColor: Palette.line,
                  ),
                  child: Text(
                    !widget.vsAi && _selecting == NexusPlayer.alpha
                        ? 'NEXT: BETA FORCES'
                        : 'ENTER THE NEXUS',
                    style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _color(NexusForce force) => switch (force) {
    NexusForce.voidForce => Palette.violet,
    NexusForce.tide => Palette.cyan,
    NexusForce.nova => Palette.gold,
    NexusForce.life => Palette.lime,
    NexusForce.chaos => Palette.coral,
    NexusForce.chronos => Colors.lightBlueAccent,
  };

  IconData _icon(NexusForce force) => switch (force) {
    NexusForce.voidForce => Icons.blur_on_rounded,
    NexusForce.tide => Icons.water_rounded,
    NexusForce.nova => Icons.flare_rounded,
    NexusForce.life => Icons.spa_rounded,
    NexusForce.chaos => Icons.broken_image_rounded,
    NexusForce.chronos => Icons.history_rounded,
  };
}
