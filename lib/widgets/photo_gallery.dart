import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/spot.dart';
import '../services/photo_service.dart';

/// All photos near a spot as thumbnails. Tap one to open the large viewer.
///
/// [vertical] = true: a scrolling grid (the right-hand 30% panel on wide
/// screens). false: a horizontal strip (phones).
class PhotoGallery extends StatefulWidget {
  const PhotoGallery({super.key, required this.spot, this.vertical = true});
  final Spot spot;
  final bool vertical;

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  late final Future<List<SpotPhoto>> _photos = PhotoService.instance
      .near(widget.spot.location, radiusMeters: widget.spot.photoRadius);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FutureBuilder<List<SpotPhoto>>(
      future: _photos,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final photos = snap.data ?? const [];
        final header = Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Row(children: [
            const Icon(Icons.photo_library_outlined, size: 20),
            const SizedBox(width: 6),
            Text('Photos (${photos.length})', style: text.titleMedium),
          ]),
        );
        if (photos.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              header,
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('No photos for this spot yet.'),
              ),
            ],
          );
        }

        Widget tile(int i) => _Thumb(
              photo: photos[i],
              onTap: () => PhotoViewer.open(context, photos, i),
            );

        final footer = Padding(
          padding: const EdgeInsets.all(6),
          child: Text(
            'From Wikimedia Commons. Tap a photo to enlarge and see its credit.',
            style: text.bodySmall,
          ),
        );

        if (!widget.vertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              header,
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) =>
                      SizedBox(width: 150, child: tile(i)),
                ),
              ),
              footer,
            ],
          );
        }

        return CustomScrollView(slivers: [
          SliverToBoxAdapter(child: header),
          SliverLayoutBuilder(builder: (context, c) {
            final cols = c.crossAxisExtent > 420 ? 3 : 2;
            return SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 4 / 3,
              ),
              itemCount: photos.length,
              itemBuilder: (_, i) => tile(i),
            );
          }),
          SliverToBoxAdapter(child: footer),
        ]);
      },
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.photo, required this.onTap});
  final SpotPhoto photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Material(
        color: bg,
        child: InkWell(
          onTap: onTap,
          child: Ink.image(
            image: NetworkImage(photo.thumbUrl),
            fit: BoxFit.cover,
            onImageError: (_, __) {},
          ),
        ),
      ),
    );
  }
}

/// Full-screen viewer: large photo, close button, arrows, zoom, credit.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.photos, required this.start});
  final List<SpotPhoto> photos;
  final int start;

  static Future<void> open(
      BuildContext context, List<SpotPhoto> photos, int start) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (_) => PhotoViewer(photos: photos, start: start),
    );
  }

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final _pages = PageController(initialPage: widget.start);
  late int _index = widget.start;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = (_index + delta).clamp(0, widget.photos.length - 1);
    _pages.animateToPage(next,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photos[_index];
    const white = TextStyle(color: Colors.white);
    // On phones people swipe, so the arrow buttons are hidden there.
    final phone = MediaQuery.sizeOf(context).width < 600;
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      // SafeArea keeps the close button clear of phone notches.
      child: SafeArea(child: Stack(children: [
        PageView.builder(
          controller: _pages,
          itemCount: widget.photos.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => InteractiveViewer(
            maxScale: 4,
            child: Center(
              child: Image.network(
                widget.photos[i].largeUrl,
                fit: BoxFit.contain,
                loadingBuilder: (c, child, p) => p == null
                    ? child
                    : Stack(alignment: Alignment.center, children: [
                        // Show the thumbnail while the large one loads.
                        Image.network(widget.photos[i].thumbUrl,
                            fit: BoxFit.contain),
                        const CircularProgressIndicator(),
                      ]),
                errorBuilder: (_, __, ___) => Image.network(
                    widget.photos[i].thumbUrl,
                    fit: BoxFit.contain),
              ),
            ),
          ),
        ),
        // Close
        Positioned(
          top: 12,
          right: 12,
          child: IconButton.filled(
            tooltip: 'Close',
            style: IconButton.styleFrom(backgroundColor: Colors.black54),
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        // Counter
        Positioned(
          top: 22,
          left: 16,
          child: Text('${_index + 1} / ${widget.photos.length}', style: white),
        ),
        // Arrows
        if (!phone && _index > 0)
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton.filled(
                tooltip: 'Previous',
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () => _go(-1),
              ),
            ),
          ),
        if (!phone && _index < widget.photos.length - 1)
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton.filled(
                tooltip: 'Next',
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.chevron_right, color: Colors.white),
                onPressed: () => _go(1),
              ),
            ),
          ),
        // Credit
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            color: Colors.black54,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: InkWell(
              onTap: photo.pageUrl.isEmpty
                  ? null
                  : () => launchUrl(Uri.parse(photo.pageUrl),
                      mode: LaunchMode.externalApplication),
              child: Text(
                  phone
                      ? 'Photo: ${photo.credit}\nSwipe for more · tap for details'
                      : 'Photo: ${photo.credit}  (tap for details)',
                  style: white,
                  textAlign: TextAlign.center),
            ),
          ),
        ),
      ])),
    );
  }
}
