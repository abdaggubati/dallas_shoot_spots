import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/spot.dart';
import '../services/photo_service.dart';

/// Swipeable photos taken near a spot, each with its required credit line.
class PhotoCarousel extends StatefulWidget {
  const PhotoCarousel({super.key, required this.spot, this.height = 230});
  final Spot spot;
  final double height;

  @override
  State<PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<PhotoCarousel> {
  late final Future<List<SpotPhoto>> _photos = PhotoService.instance
      .near(widget.spot.location, radiusMeters: widget.spot.photoRadius);
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<List<SpotPhoto>>(
      future: _photos,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return _placeholder(scheme, const CircularProgressIndicator());
        }
        final photos = snap.data ?? const [];
        if (photos.isEmpty) {
          return _placeholder(
            scheme,
            const Text('No photos for this spot yet'),
          );
        }
        final current = photos[_page.clamp(0, photos.length - 1)];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: widget.height,
                child: Stack(children: [
                  PageView.builder(
                    itemCount: photos.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) => Image.network(
                      photos[i].imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      loadingBuilder: (c, child, progress) => progress == null
                          ? child
                          : Container(color: scheme.surfaceContainerHighest),
                      errorBuilder: (_, __, ___) => Container(
                        color: scheme.surfaceContainerHighest,
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                  if (photos.length > 1)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('${_page + 1} / ${photos.length}',
                            style: const TextStyle(color: Colors.white)),
                      ),
                    ),
                ]),
              ),
            ),
            InkWell(
              onTap: current.pageUrl.isEmpty
                  ? null
                  : () => launchUrl(Uri.parse(current.pageUrl),
                      mode: LaunchMode.externalApplication),
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Photo: ${current.credit}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _placeholder(ColorScheme scheme, Widget child) => Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: child,
      );
}
