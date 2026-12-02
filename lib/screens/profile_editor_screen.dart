import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'avatar_crop_screen.dart';
import 'package:country_picker/country_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../app.dart';
import '../l10n/translations.dart';
import '../game/player_profile.dart';

class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({super.key});

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _title = TextEditingController();
  final _country = TextEditingController();
  final _region = TextEditingController();
  X12OPlayerProfile _profile = X12OPlayerProfile.defaults;
  String? _avatarPath;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await X12OProfileStore.load();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _name.text = profile.name;
      _bio.text = profile.bio;
      _title.text = profile.title;
      _country.text = profile.country;
      _region.text = profile.region;
      _avatarPath = profile.avatarPath;
      _loading = false;
    });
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
        _country.text = '${selected.flagEmoji} ${selected.getTranslatedName(context) ?? selected.name}';
        setState(() {});
      },
    );
  }

  Future<void> _choosePhoto() async {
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

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(x12oText(context, 'A player name is required.'))));
      return;
    }
    setState(() => _saving = true);
    final updated = _profile.copyWith(
      name: name,
      bio: _bio.text.trim(),
      title: _title.text.trim().isEmpty ? 'Rising Rival' : _title.text.trim(),
      country: _country.text.trim(),
      region: _region.text.trim(),
      avatarPath: _avatarPath,
      clearAvatar: _avatarPath == null && _profile.avatarPath != null,
    );
    await X12OProfileStore.save(updated);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _title.dispose();
    _country.dispose();
    _region.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(x12oText(context, 'EDIT PLAYER PROFILE'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
    ),
    body: _loading
        ? Center(child: CircularProgressIndicator(color: Palette.cyan))
        : ListView(
            padding: EdgeInsets.fromLTRB(22, 18, 22, 30),
            children: [
              Container(
                padding: EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF20384C), Palette.panel], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Palette.cyan.withValues(alpha: .25)),
                ),
                child: Column(children: [
                  _Avatar(path: _avatarPath),
                  SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _choosePhoto,
                    icon: Icon(Icons.add_a_photo_outlined),
                    label: Text(x12oText(context, 'CHOOSE PROFILE PHOTO')),
                  ),
                  if (_avatarPath != null)
                    TextButton.icon(
                      onPressed: () => setState(() => _avatarPath = null),
                      icon: Icon(Icons.delete_outline_rounded, size: 16),
                      label: Text(x12oText(context, 'REMOVE PHOTO')),
                    ),
                ]),
              ),
              SizedBox(height: 24),
              _Label(x12oText(context, 'DISPLAY NAME')),
              TextField(
                controller: _name,
                maxLength: 18,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(hintText: x12oText(context, 'Your player name')),
              ),
              SizedBox(height: 15),
              _Label(x12oText(context, 'PLAYER TITLE')),
              TextField(
                controller: _title,
                maxLength: 22,
                decoration: InputDecoration(hintText: 'Rising Rival'),
              ),
              SizedBox(height: 15),
              _Label(x12oText(context, 'COUNTRY')),
              InkWell(
                onTap: _pickCountry,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    suffixIcon: Icon(Icons.expand_more_rounded, color: Palette.cyan),
                  ),
                  child: Text(
                    _country.text.isEmpty ? x12oText(context, 'SELECT COUNTRY') : _country.text,
                    style: TextStyle(
                      color: _country.text.isEmpty ? Palette.muted : Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 15),
              _Label(x12oText(context, 'CITY / REGION')),
              TextField(controller: _region, maxLength: 50),
              SizedBox(height: 15),
              _Label(x12oText(context, 'ABOUT YOU')),
              TextField(
                controller: _bio,
                maxLength: 90,
                maxLines: 3,
                decoration: InputDecoration(hintText: x12oText(context, 'Tell rivals a little about yourself')),
              ),
              SizedBox(height: 24),
              Container(
                padding: EdgeInsets.all(15),
                decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: Palette.line)),
                child: Row(children: [
                  Icon(Icons.shield_outlined, color: Palette.cyan),
                  SizedBox(width: 10),
                  Expanded(child: Text(x12oText(context, 'Your player details sync securely to X12O. Your profile photo stays on this device for now.'), style: TextStyle(color: Palette.muted, fontSize: 11, height: 1.5))),
                ]),
              ),
              SizedBox(height: 22),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(x12oText(context, 'SAVE PROFILE')),
              ),
            ],
          ),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.path});
  final String? path;

  @override
  Widget build(BuildContext context) {
    final exists = X12OProfileStore.avatarExists(path);
    return CircleAvatar(
      radius: 48,
      backgroundColor: Palette.panel2,
      backgroundImage: exists ? FileImage(File(path!)) : null,
      child: exists ? null : Icon(Icons.person_rounded, color: Palette.cyan, size: 48),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.value);
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 7),
    child: Text(value, style: TextStyle(color: Palette.cyan, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
  );
}
