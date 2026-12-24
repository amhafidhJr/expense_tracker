import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Kweli wakati kamera au gallery imefunguliwa.
bool pickingPhoto = false;

/// Inarudisha njia ya picha. Test zinabadilisha hii.
Future<String?> Function(ImageSource) pickPhoto = (source) async {
  // Punguza ukubwa, risiti bado inasomeka
  final photo = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 75,
    requestFullMetadata: false,
  );
  return photo?.path;
};

Future<void> openPhotos(
  BuildContext context,
  List<String> photos, {
  int at = 0,
}) => openPage(context, PhotoScreen(photos, at: at));

class _Photo extends StatelessWidget {
  const _Photo(this.name, {required this.width, this.fit = BoxFit.cover});
  final String name;
  final double width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image.file(
    StoreScope.read(context).photo(name),
    fit: fit,
    alignment: fit == BoxFit.cover ? Alignment.topCenter : Alignment.center,
    cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
    gaplessPlayback: true,
    semanticLabel: 'Receipt',
    errorBuilder: (_, _, _) => const ColoredBox(
      color: lightYellow,
      child: Center(child: Icon(Icons.broken_image_outlined, size: 22)),
    ),
  );
}

// Mpaka unachorwa juu ya picha, kona zibaki safi
class _Frame extends StatelessWidget {
  const _Frame({
    required this.radius,
    required this.onTap,
    required this.child,
  });
  final double radius;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: line),
    ),
    child: Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(onTap: onTap, child: child),
    ),
  );
}

/// Picha ndogo ikibonyezwa inafunguka nzima.
class _Thumb extends StatelessWidget {
  const _Thumb(this.photos, this.at, {this.onRemove});
  final List<String> photos;
  final int at;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 88,
    height: 96,
    child: Stack(
      fit: StackFit.expand,
      children: [
        _Frame(
          radius: 12,
          onTap: () => openPhotos(context, photos, at: at),
          child: _Photo(photos[at], width: 88),
        ),
        if (onRemove != null)
          Positioned(
            top: 0,
            right: 0,
            child: Tooltip(
              message: 'Remove picture',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(10, 5, 5, 10),
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: black,
                    child: Icon(Icons.close, size: 13, color: yellow),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class PhotoField extends StatelessWidget {
  const PhotoField({super.key, required this.photos, required this.onChanged});
  final List<String> photos;
  final ValueChanged<List<String>> onChanged;

  static const _most = 6;

  Future<void> _add(BuildContext context, ImageSource source) async {
    if (pickingPhoto) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final store = StoreScope.read(context);
    pickingPhoto = true;
    try {
      final path = await pickPhoto(source);
      if (path == null || !context.mounted) return;
      onChanged([...photos, store.addPhoto(path)]);
    } catch (_) {
      if (context.mounted) {
        await showAlert(context, 'Could not add the picture');
      }
    } finally {
      pickingPhoto = false;
    }
  }

  @override
  Widget build(BuildContext context) => LabeledField(
    label: 'Receipt or picture',
    child: AnimatedSize(
      duration: motion(context, 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topLeft,
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (i, name) in photos.indexed)
            FadeIn(
              key: ValueKey(name),
              child: _Thumb(
                photos,
                i,
                onRemove: () => onChanged([
                  for (final p in photos)
                    if (p != name) p,
                ]),
              ),
            ),
          if (photos.length < _most) ...[
            _AddBox(
              'Camera',
              Icons.photo_camera_outlined,
              onTap: () => _add(context, ImageSource.camera),
            ),
            _AddBox(
              'Gallery',
              Icons.image_outlined,
              onTap: () => _add(context, ImageSource.gallery),
            ),
          ],
        ],
      ),
    ),
  );
}

class _AddBox extends StatelessWidget {
  const _AddBox(this.label, this.icon, {required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
    child: CustomPaint(
      foregroundPainter: _DashPainter(),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 88,
            height: 96,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 21),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.7),
          const Radius.circular(12),
        ),
      );
    final paint = Paint()
      ..color = black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final m in path.computeMetrics()) {
      for (var at = 0.0; at < m.length; at += 8) {
        canvas.drawPath(m.extractPath(at, at + 4.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

/// Risiti kwenye rekodi iliyohifadhiwa.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip(this.photos, {super.key});
  final List<String> photos;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: LabeledField(
      label: photos.length == 1 ? 'Receipt' : 'Receipts',
      child: photos.length > 1
          ? Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < photos.length; i++) _Thumb(photos, i),
              ],
            )
          : _Frame(
              radius: 14,
              onTap: () => openPhotos(context, photos),
              child: SizedBox(
                height: 170,
                width: double.infinity,
                child: _Photo(photos.single, width: 360),
              ),
            ),
    ),
  );
}

class PhotoScreen extends StatefulWidget {
  const PhotoScreen(this.photos, {super.key, this.at = 0});
  final List<String> photos;
  final int at;

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  late int _at = widget.at;
  late final _pages = PageController(initialPage: widget.at);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final file = StoreScope.read(context).photo(widget.photos[_at]);
    try {
      await Share.shareXFiles([XFile(file.path)]);
    } catch (_) {
      if (mounted) await showAlert(context, 'Could not send the picture');
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.photos.length;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: black,
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 54,
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                    Expanded(
                      child: Text(
                        count == 1 ? 'Receipt' : '${_at + 1} of $count',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Send',
                      onPressed: _share,
                      icon: const Icon(
                        Icons.ios_share,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _at = i),
                  children: [
                    for (final name in widget.photos)
                      InteractiveViewer(
                        maxScale: 5,
                        child: Center(
                          child: _Photo(
                            name,
                            // Kali zaidi, ili ukikuza isomeke
                            width:
                                1600 / MediaQuery.devicePixelRatioOf(context),
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
