import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'avatar_crop_screen.dart';
import 'package:country_picker/country_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../app.dart';
import '../game/player_profile.dart';
import '../l10n/translations.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}
class _OnboardingScreenState extends State<OnboardingScreen> {
  final name = TextEditingController(), country = TextEditingController(), region = TextEditingController();
  int step = 0, lesson = 0;
  String? avatar;
  static const lessons = [
    ('THE HEX FIELD', 'Two commanders enter a 37-cell hex battlefield. Each controls an immutable Anchor and begins with two connected nodes.'),
    ('BUILD YOUR NETWORK', 'Deploy beside your connected network. Move only connected nodes. Breaking a chain disconnects its outer nodes from scoring and connected actions.'),
    ('CLAIM THE RELAYS', 'Seven Relay sites decide control. Hold the center and four more to claim NEXUS DOMINANCE, then survive the rival’s complete reply.'),
    ('UNLEASH YOUR FORCES', 'Choose two of six forces: VOID, TIDE, NOVA, LIFE, CHAOS and CHRONOS. Spend Action Points and Energy wisely to win through dominance or the judges’ scorecard.'),
  ];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await X12OProfileStore.load();
    if (!mounted) return;
    name.text = p.name == 'Player' ? '' : p.name; country.text = p.country; region.text = p.region; avatar = p.avatarPath; setState(() {});
  }
  void _pickCountry() {
    showCountryPicker(
      context: context,
      showPhoneCode: false,
      searchAutofocus: true,
      favorite: const ['MA'],
      countryListTheme: CountryListThemeData(
        backgroundColor: Palette.panel,
        textStyle: const TextStyle(color: Colors.white, fontSize: 14),
        flagSize: 25,
        bottomSheetHeight: MediaQuery.sizeOf(context).height * .72,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        inputDecoration: InputDecoration(
          hintText: x12oText(context, 'SEARCH COUNTRY'),
          prefixIcon: const Icon(Icons.search_rounded, color: Palette.cyan),
          filled: true,
          fillColor: Palette.ink,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Palette.line),
          ),
        ),
      ),
      onSelect: (selected) {
        country.text = '${selected.flagEmoji} ${selected.getTranslatedName(context) ?? selected.name}';
        setState(() {});
      },
    );
  }

  Future<void> _photo() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 95,
    );
    if (picked == null || !mounted) return;
    final imageBytes = await File(picked.path).readAsBytes();
    if (!mounted) return;
    final cropped = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(builder: (_) => AvatarCropScreen(imageBytes: imageBytes)),
    );
    if (cropped == null || !mounted) return;
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/x12o_avatar.png');
    await file.writeAsBytes(cropped, flush: true);
    if (mounted) setState(() => ${path.includes("onboarding")?"avatar":"_avatarPath"} = file.path);
  }
  Future<void> _next() async {
    if (step == 0) {
      if (name.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(x12oText(context, 'Choose a player name to continue.')))); return; }
      final p = await X12OProfileStore.load();
      await X12OProfileStore.save(p.copyWith(name: name.text.trim(), country: country.text.trim(), region: region.text.trim(), avatarPath: avatar, clearAvatar: avatar == null));
      if (mounted) setState(() => step = 1);
    } else if (lesson < lessons.length - 1) {
      setState(() => lesson++);
    } else {
      await X12OProfileStore.completeOnboarding();
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const HomeScreen()));
    }
  }
  @override
  void dispose() { name.dispose(); country.dispose(); region.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final profile = step == 0;
    final current = lessons[lesson];
    return Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Text('X12O', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 4, fontSize: 18)), const Spacer(), Text(profile ? '01 / 02' : '02 / 02', style: const TextStyle(color: Palette.muted))]),
      const SizedBox(height: 18),
      LinearProgressIndicator(value: profile ? .35 : .55 + (lesson + 1) / lessons.length * .45, color: Palette.cyan, backgroundColor: Palette.panel2),
      const SizedBox(height: 24),
      Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 280), child: profile ? _profile() : _lesson(current.$1, current.$2))),
      Row(children: [
        if (!profile) TextButton(onPressed: () => setState(() { if (lesson > 0) { lesson--; } else { step = 0; } }), child: Text(x12oText(context, 'BACK'))),
        const Spacer(),
        FilledButton(onPressed: _next, child: Text(x12oText(context, profile ? 'CONTINUE' : lesson == lessons.length - 1 ? 'ENTER X12O' : 'NEXT LESSON'))),
      ]),
    ]))));
  }
  Widget _profile() => ListView(key: const ValueKey('profile'), children: [
    Text(x12oText(context, 'CREATE YOUR IDENTITY'), style: const TextStyle(color: Palette.cyan, fontWeight: FontWeight.w900, letterSpacing: 2)),
    const SizedBox(height: 10), Text(x12oText(context, 'Every rival has a story.'), style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 8), Text(x12oText(context, 'Set up your player profile before entering the Nexus.'), style: const TextStyle(color: Palette.muted)),
    const SizedBox(height: 22),
    DropdownButtonFormField<String>(
      value: X12OApp.locale.value.languageCode,
      decoration: InputDecoration(labelText: x12oText(context, 'LANGUAGE')),
      items: x12oLocales.map((locale) => DropdownMenuItem(
        value: locale.languageCode,
        child: Text(x12oLanguageNames[locale.languageCode] ?? locale.languageCode),
      )).toList(),
      onChanged: (value) {
        if (value != null) X12OApp.setLocale(value);
      },
    ),
    const SizedBox(height: 14),
    Center(child: GestureDetector(onTap: _photo, child: CircleAvatar(radius: 48, backgroundColor: Palette.panel2, backgroundImage: X12OProfileStore.avatarExists(avatar) ? FileImage(File(avatar!)) : null, child: X12OProfileStore.avatarExists(avatar) ? null : const Icon(Icons.add_a_photo, size: 34, color: Palette.cyan)))),
    const SizedBox(height: 18),
    TextField(controller: name, maxLength: 18, decoration: InputDecoration(labelText: x12oText(context, 'PLAYER NAME'))),
    const SizedBox(height: 10),
    InkWell(
      onTap: _pickCountry,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: x12oText(context, 'COUNTRY'),
          suffixIcon: const Icon(Icons.expand_more_rounded, color: Palette.cyan),
        ),
        child: Text(
          country.text.isEmpty ? x12oText(context, 'SELECT COUNTRY') : country.text,
          style: TextStyle(
            color: country.text.isEmpty ? Palette.muted : Colors.white,
            fontSize: 14,
          ),
        ),
      ),
    ),
    const SizedBox(height: 10), TextField(controller: region, maxLength: 50, decoration: InputDecoration(labelText: x12oText(context, 'CITY / REGION (OPTIONAL)'))),
    Text(x12oText(context, 'Location is optional and shown on your profile.'), style: const TextStyle(color: Palette.muted, fontSize: 11)),
  ]);
  Widget _lesson(String title, String body) => ListView(key: ValueKey('lesson-' + lesson.toString()), children: [
    Text(x12oText(context, 'LEARN BEFORE YOU PLAY'), style: const TextStyle(color: Palette.cyan, fontWeight: FontWeight.w900, letterSpacing: 2)),
    const SizedBox(height: 12), Text(x12oText(context, title), style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 12), Text(x12oText(context, body), style: const TextStyle(color: Palette.muted, height: 1.7, fontSize: 14)),
    const SizedBox(height: 26),
    Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(22), border: Border.all(color: Palette.cyan.withValues(alpha: .25))), child: Column(children: [
      Icon([Icons.hexagon, Icons.hub_rounded, Icons.adjust_rounded, Icons.auto_awesome_rounded][lesson], color: Palette.cyan, size: 45),
      const SizedBox(height: 20),
      if (lesson == 0) _hexField() else if (lesson == 1) _network() else if (lesson == 2) _relays() else _forces(),
    ])),
    const SizedBox(height: 20), Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(4, (i) => AnimatedContainer(duration: const Duration(milliseconds: 180), margin: const EdgeInsets.all(4), width: i == lesson ? 24 : 7, height: 7, decoration: BoxDecoration(color: i == lesson ? Palette.cyan : Palette.line, borderRadius: BorderRadius.circular(8))))),
  ]);
  Widget _hexField() => Wrap(
    alignment: WrapAlignment.center,
    spacing: 4,
    runSpacing: 4,
    children: List.generate(19, (index) => Icon(
      Icons.hexagon,
      size: 22,
      color: index == 9 ? Palette.gold : index.isEven ? Palette.cyan : Palette.violet.withValues(alpha: .75),
    )),
  );

  Widget _network() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _node(Palette.cyan),
      Container(width: 34, height: 2, color: Palette.cyan),
      _node(Palette.cyan),
      Container(width: 34, height: 2, color: Palette.cyan),
      _node(Palette.cyan),
    ],
  );

  Widget _node(Color color) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: .16),
      border: Border.all(color: color, width: 2),
      boxShadow: [BoxShadow(color: color.withValues(alpha: .25), blurRadius: 12)],
    ),
    child: Icon(Icons.hub_rounded, color: color, size: 18),
  );

  Widget _relays() => Wrap(
    alignment: WrapAlignment.center,
    spacing: 12,
    runSpacing: 12,
    children: List.generate(7, (index) => Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Palette.gold.withValues(alpha: index == 0 ? .24 : .10),
        border: Border.all(color: Palette.gold.withValues(alpha: index == 0 ? 1 : .55)),
        boxShadow: index == 0 ? [BoxShadow(color: Palette.gold.withValues(alpha: .28), blurRadius: 12)] : null,
      ),
      child: Icon(Icons.star_rounded, size: 14, color: Palette.gold),
    )),
  );

  Widget _forces() => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final force in ['VOID', 'TIDE', 'NOVA', 'LIFE', 'CHAOS', 'CHRONOS'])
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Palette.violet.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Palette.violet.withValues(alpha: .45)),
          ),
          child: Text(force, style: const TextStyle(color: Palette.violet, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ),
    ],
  );
}
