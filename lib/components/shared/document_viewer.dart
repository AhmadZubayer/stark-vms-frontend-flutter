import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import 'record_card.dart';
import 'signed_download.dart';

Uri inlineFileUrl(Uri signed) => signed.replace(
  queryParameters: Map.of(signed.queryParameters)..remove('download'),
);

Future<void> showDocumentViewer(
  BuildContext context, {
  required String title,
  required Future<Uri> Function() sign,
  required bool pdf,
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Close document',
  barrierColor: Colors.black54,
  transitionDuration: MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 260),
  pageBuilder: (context, _, _) {
    final viewport = MediaQuery.sizeOf(context);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SizedBox(
            width: viewport.width * (viewport.width >= 800 ? .60 : .96),
            height: viewport.height * .88,
            child: _DocumentViewer(title: title, sign: sign, pdf: pdf),
          ),
        ),
      ),
    );
  },
  transitionBuilder: (_, animation, _, child) {
    final motion = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: motion,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, -.22),
          end: Offset.zero,
        ).animate(motion),
        child: child,
      ),
    );
  },
);

class _DocumentViewer extends StatefulWidget {
  const _DocumentViewer({
    required this.title,
    required this.sign,
    required this.pdf,
  });
  final String title;
  final Future<Uri> Function() sign;
  final bool pdf;

  @override
  State<_DocumentViewer> createState() => _DocumentViewerState();
}

class _DocumentViewerState extends State<_DocumentViewer> {
  final _controller = PdfViewerController();
  PdfTextSearcher? _searcher;
  late Future<Uri> _uri = widget.sign();

  @override
  void dispose() {
    _searcher?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searcher = _searcher;
    return Material(
      color: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Close document',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    widget.title,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Download',
                  icon: const Icon(Icons.download_outlined),
                  onPressed: () => runAction(
                    context,
                    () => showSignedDownload(context, widget.sign),
                  ),
                ),
              ],
            ),
          ),
          if (searcher != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search PDF',
                        isDense: true,
                      ),
                      onChanged: (value) => searcher.startTextSearch(value),
                      onSubmitted: (_) => searcher.goToNextMatch(),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Previous match',
                    onPressed: searcher.goToPrevMatch,
                    icon: const Icon(Icons.keyboard_arrow_up),
                  ),
                  IconButton(
                    tooltip: 'Next match',
                    onPressed: searcher.goToNextMatch,
                    icon: const Icon(Icons.keyboard_arrow_down),
                  ),
                  IconButton(
                    tooltip: 'Zoom out',
                    onPressed: _controller.zoomDown,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  IconButton(
                    tooltip: 'Zoom in',
                    onPressed: _controller.zoomUp,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<Uri>(
              future: _uri,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () {
                        final link = widget.sign();
                        setState(() {
                          _searcher?.dispose();
                          _searcher = null;
                          _uri = link;
                        });
                      },
                      child: const Text('Could not open the document. Retry'),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final url = inlineFileUrl(snapshot.requireData);
                if (!widget.pdf) return ZoomableNetworkImage(uri: url);
                return PdfViewer.uri(
                  url,
                  controller: _controller,
                  params: PdfViewerParams(
                    onViewerReady: (_, _) {
                      if (mounted && _searcher == null) {
                        setState(
                          () => _searcher = PdfTextSearcher(_controller),
                        );
                      }
                    },
                    pagePaintCallbacks: [
                      (canvas, rect, page) => _searcher
                          ?.pageTextMatchPaintCallback(canvas, rect, page),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ZoomableNetworkImage extends StatelessWidget {
  const ZoomableNetworkImage({super.key, required this.uri});
  final Uri uri;

  @override
  Widget build(BuildContext context) => InteractiveViewer(
    maxScale: 5,
    child: Center(
      child: Image.network(
        uri.toString(),
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : const Center(child: CircularProgressIndicator()),
        errorBuilder: (_, _, _) =>
            const Center(child: Text('Could not load the image.')),
      ),
    ),
  );
}

class FleetPhoto extends StatefulWidget {
  const FleetPhoto({super.key, required this.load});
  final Future<Uri> Function() load;

  @override
  State<FleetPhoto> createState() => _FleetPhotoState();
}

class _FleetPhotoState extends State<FleetPhoto> {
  late Future<Uri> _photo = widget.load();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: SizedBox(
      height: 205,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: FutureBuilder<Uri>(
            future: _photo,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () {
                      final photo = widget.load();
                      setState(() {
                        _photo = photo;
                      });
                    },
                    child: const Text('Could not load the photo. Retry'),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return ZoomableNetworkImage(
                uri: inlineFileUrl(snapshot.requireData),
              );
            },
          ),
        ),
      ),
    ),
  );
}
