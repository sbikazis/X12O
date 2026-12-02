import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/translations.dart';

class AvatarCropScreen extends StatefulWidget {
  const AvatarCropScreen({super.key, required this.imageBytes});

  final Uint8List imageBytes;

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  final CropController _controller = CropController();
  bool _cropping = false;

  void _finish(CropResult result) {
    if (!mounted) return;
    switch (result) {
      case CropSuccess(:final croppedImage):
        Navigator.of(context).pop<Uint8List>(croppedImage);
      case CropFailure(:final cause):
        setState(() => _cropping = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${x12oText(context, 'IMAGE CROP FAILED')}: $cause')),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(x12oText(context, 'POSITION YOUR AVATAR')),
      leading: IconButton(
        tooltip: x12oText(context, 'CANCEL'),
        icon: const Icon(Icons.close_rounded),
        onPressed: () => Navigator.of(context).pop(),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 18),
            child: Text(
              x12oText(context, 'Drag to reposition and pinch to zoom. Your avatar is cropped to a circle.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Palette.muted, height: 1.5),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Crop(
                  image: widget.imageBytes,
                  controller: _controller,
                  withCircleUi: true,
                  interactive: true,
                  fixCropRect: true,
                  aspectRatio: 1,
                  baseColor: Palette.ink,
                  maskColor: Colors.black.withValues(alpha: .68),
                  radius: 200,
                  willUpdateScale: (scale) => scale < 5,
                  onCropped: _finish,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: FilledButton.icon(
              onPressed: _cropping ? null : () {
                setState(() => _cropping = true);
                _controller.cropCircle();
              },
              icon: _cropping
                  ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check_rounded),
              label: Text(x12oText(context, _cropping ? 'PROCESSING' : 'USE THIS AVATAR')),
            ),
          ),
        ],
      ),
    ),
  );
}
