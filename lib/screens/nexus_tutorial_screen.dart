import 'package:flutter/material.dart';

import '../app.dart';

class NexusTutorialScreen extends StatefulWidget {
  const NexusTutorialScreen({super.key});

  @override
  State<NexusTutorialScreen> createState() => _NexusTutorialScreenState();
}

class _NexusTutorialScreenState extends State<NexusTutorialScreen> {
  int _step = 0;

  static const _steps = <_TutorialStep>[
    _TutorialStep(
      eyebrow: 'THE BATTLEFIELD',
      title: '37 CELLS. 7 RELAYS. ONE NEXUS.',
      body: 'The board is a hexagon. Your Anchor is your home core. The seven glowing Relay sites are the objectives that decide control.',
      icon: Icons.hexagon_rounded,
      color: Palette.violet,
      facts: ['37 legal hex cells', '7 Relay objectives', '1 protected Anchor per player'],
    ),
    _TutorialStep(
      eyebrow: 'THE LIVING NETWORK',
      title: 'CONNECTION IS POWER.',
      body: 'Your nodes are active only while a friendly chain links them to your Anchor. Connected nodes can move, strike, score Relays and use abilities. A severed node stays on the board, but loses those powers.',
      icon: Icons.hub_rounded,
      color: Palette.cyan,
      facts: ['Build outward from your Anchor', 'Keep chains connected', 'Cut enemy links to disrupt control'],
    ),
    _TutorialStep(
      eyebrow: 'YOUR TURN',
      title: 'TWO ACTIONS. EVERY TURN.',
      body: 'You receive 2 Action Points (AP). Most actions cost 1 AP and Energy. Spend carefully: Energy regenerates by 2 at the start of each of your turns after your first, up to 6.',
      icon: Icons.bolt_rounded,
      color: Palette.gold,
      facts: ['2 AP each turn · unused AP expire', 'Start with 3 Energy · cap 6', '25 seconds to complete each action'],
    ),
    _TutorialStep(
      eyebrow: 'CORE ACTIONS',
      title: 'BUILD. REPOSITION. BREAK.',
      body: 'DEPLOY extends your connected network. MOVE shifts a connected node one adjacent cell. STRIKE attacks an adjacent enemy node; a Shield absorbs one hit. FORTIFY gives a friendly node a Shield. WAIT spends an AP without Energy.',
      icon: Icons.grid_view_rounded,
      color: Palette.lime,
      facts: ['DEPLOY · expand from your network', 'MOVE / STRIKE · reposition or attack', 'FORTIFY / WAIT · protect or pass'],
    ),
    _TutorialStep(
      eyebrow: 'THE SIX FORCES',
      title: 'CHOOSE TWO. MASTER THEM.',
      body: 'Each player selects two distinct Forces. Each chosen ability costs 1 AP and its listed Energy. In timed formats, each is usable once per round; Endless uses a 10-turn cooldown.',
      icon: Icons.auto_awesome_rounded,
      color: Palette.violet,
      facts: ['VOID · displace an enemy node', 'TIDE · reconnect a stranded node', 'NOVA · overcharge a shield', 'LIFE · restore a recently destroyed node', 'CHAOS · suppress an enemy Relay', 'CHRONOS · echo your previous move'],
    ),
    _TutorialStep(
      eyebrow: 'HOW TO WIN',
      title: 'CONTROL THE NEXUS.',
      body: 'Claim the central Relay and four others, then hold all five through the opponent’s complete response turn. You can also win by collapsing the enemy network. If a timed match reaches the buzzer, objective scorecards decide the result.',
      icon: Icons.emoji_events_rounded,
      color: Palette.gold,
      facts: ['NEXUS DOMINANCE · hold 5 Relays including center', 'CORE COLLAPSE · leave no viable reconnection', 'JUDGES · objective control, network and tactics'],
    ),
  ];

  void _next() {
    if (_step == _steps.length - 1) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];
    return Scaffold(
      backgroundColor: Palette.ink,
      appBar: AppBar(
        title: const Text('NEXUS FIELD GUIDE',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('FIELD GUIDE  /  0${_step + 1}',
                    style: const TextStyle(color: Palette.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const Spacer(),
                  Text('${_step + 1} OF ${_steps.length}',
                    style: TextStyle(color: step.color, fontSize: 9, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 9),
              Row(children: List.generate(_steps.length, (index) => Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 4,
                  margin: EdgeInsets.only(right: index == _steps.length - 1 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: index <= _step ? step.color : Palette.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ))),
              const SizedBox(height: 22),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Palette.panel,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: step.color.withValues(alpha: .35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: step.color.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(19),
                            border: Border.all(color: step.color.withValues(alpha: .3)),
                          ),
                          child: Icon(step.icon, color: step.color, size: 31),
                        ),
                        const SizedBox(height: 22),
                        Text(step.eyebrow,
                          style: TextStyle(color: step.color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
                        const SizedBox(height: 9),
                        Text(step.title,
                          style: const TextStyle(fontSize: 25, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                        const SizedBox(height: 13),
                        Text(step.body,
                          style: const TextStyle(color: Palette.muted, fontSize: 13, height: 1.65)),
                        const SizedBox(height: 20),
                        const Divider(color: Palette.line),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.separated(
                            itemCount: step.facts.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) => Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.check_circle_rounded, size: 16, color: step.color),
                                const SizedBox(width: 9),
                                Expanded(child: Text(step.facts[index],
                                  style: const TextStyle(fontSize: 11, height: 1.45, fontWeight: FontWeight.w700))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Palette.line),
                        minimumSize: const Size(54, 50),
                      ),
                      child: const Icon(Icons.arrow_back_rounded),
                    ),
                  if (_step > 0) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _next,
                      icon: Icon(_step == _steps.length - 1 ? Icons.check_rounded : Icons.arrow_forward_rounded),
                      label: Text(_step == _steps.length - 1 ? 'I’M READY' : 'CONTINUE'),
                      style: FilledButton.styleFrom(
                        backgroundColor: step.color,
                        foregroundColor: Palette.ink,
                        minimumSize: const Size(0, 50),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TutorialStep {
  const _TutorialStep({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
    required this.facts,
  });

  final String eyebrow;
  final String title;
  final String body;
  final IconData icon;
  final Color color;
  final List<String> facts;
}
