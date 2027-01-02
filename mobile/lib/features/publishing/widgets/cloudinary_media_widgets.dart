import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/nexaryx_colors.dart';
import '../../../core/utils/link_launcher.dart';
import '../../../core/widgets/design_system.dart';
import '../cloudinary_media_service.dart';
import '../publishing_models.dart';

/// Optional test/screenshot scope allowing deterministic local asset providers
/// in offline CI widget/screenshot tests without touching production code paths.
class CyberelleMediaTestOverrides extends InheritedWidget {
  const CyberelleMediaTestOverrides({
    super.key,
    required this.imageProviderBuilder,
    super.child = const SizedBox.shrink(),
  });

  final ImageProvider<Object> Function(String url)? imageProviderBuilder;

  static CyberelleMediaTestOverrides? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<CyberelleMediaTestOverrides>();
  }

  @override
  bool updateShouldNotify(covariant CyberelleMediaTestOverrides oldWidget) =>
      oldWidget.imageProviderBuilder != imageProviderBuilder;
}

/// Safe, bounded, theme-adaptive Cloudinary network image with skeleton loading
/// and graceful retry/fallback states.
class CyberelleNetworkImage extends StatefulWidget {
  const CyberelleNetworkImage({
    super.key,
    required this.url,
    this.semanticLabel,
    this.fit = BoxFit.cover,
    this.aspectRatio,
    this.borderRadius = 16,
    this.fallbackIcon = Icons.image_outlined,
    this.maxDecodeWidth = 1200,
    this.imageProviderBuilder,
    this.unavailableLabel,
  });

  final String url;
  final String? semanticLabel;
  final BoxFit fit;
  final double? aspectRatio;
  final double borderRadius;
  final IconData fallbackIcon;
  final int maxDecodeWidth;
  final ImageProvider<Object> Function(String url)? imageProviderBuilder;
  final String? unavailableLabel;

  @override
  State<CyberelleNetworkImage> createState() => _CyberelleNetworkImageState();
}

class _CyberelleNetworkImageState extends State<CyberelleNetworkImage> {
  int _retryNonce = 0;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final safeUrl = CloudinaryUrlPolicy.sanitizeOrNull(widget.url);
    final testBuilder = widget.imageProviderBuilder ??
        CyberelleMediaTestOverrides.maybeOf(context)?.imageProviderBuilder;

    Widget content;
    if (safeUrl == null) {
      content = _buildFallback(p, allowRetry: false);
    } else {
      final baseProvider = testBuilder != null
          ? testBuilder(safeUrl)
          : NetworkImage(safeUrl);
      content = LayoutBuilder(
        builder: (context, constraints) {
          final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
          final widthPx = constraints.hasBoundedWidth && constraints.maxWidth > 0
              ? (constraints.maxWidth * dpr)
                  .round()
                  .clamp(120, widget.maxDecodeWidth)
              : null;
          final provider = (testBuilder == null && widthPx != null)
              ? ResizeImage(baseProvider, width: widthPx)
              : baseProvider;

          return Image(
            key: ValueKey('$safeUrl#$_retryNonce'),
            image: provider,
            fit: widget.fit,
            semanticLabel: widget.semanticLabel,
            frameBuilder: (context, child, frame, wasSync) {
              if (wasSync || frame != null) {
                return AnimatedOpacity(
                  opacity: 1,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOut,
                  child: child,
                );
              }
              return const NexaryxSkeleton(
                width: double.infinity,
                height: double.infinity,
                radius: 0,
              );
            },
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const NexaryxSkeleton(
                width: double.infinity,
                height: double.infinity,
                radius: 0,
              );
            },
            errorBuilder: (_, __, ___) => _buildFallback(p, allowRetry: true),
          );
        },
      );
    }

    if (widget.aspectRatio != null) {
      content = AspectRatio(aspectRatio: widget.aspectRatio!, child: content);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: content,
    );
  }

  Widget _buildFallback(NexaryxPalette p, {required bool allowRetry}) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.tint,
            p.lavender.withValues(alpha: p.brightness == Brightness.dark ? 0.25 : 0.7),
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.fallbackIcon, size: 30, color: p.sub),
              if (widget.unavailableLabel != null) ...[
                const SizedBox(height: 6),
                Text(
                  widget.unavailableLabel!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.sub, fontSize: 11.5),
                ),
              ],
              if (allowRetry) ...[
                const SizedBox(height: 4),
                IconButton(
                  iconSize: 18,
                  color: p.gold,
                  onPressed: () => setState(() => _retryNonce++),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Resolves an authenticated private Cloudinary image strictly via M3/M6
/// [PrivateMediaGateway], renewing automatically once on expiration and
/// displaying a calm locked state for unauthorized/guest viewers.
class CyberellePrivateMediaImage extends StatefulWidget {
  const CyberellePrivateMediaImage({
    super.key,
    required this.mediaId,
    required this.gateway,
    required this.strings,
    this.variant = PrivateMediaVariant.card800,
    this.aspectRatio = 16 / 9,
    this.borderRadius = 16,
  });

  final String mediaId;
  final PrivateMediaGateway gateway;
  final AppStrings strings;
  final PrivateMediaVariant variant;
  final double aspectRatio;
  final double borderRadius;

  @override
  State<CyberellePrivateMediaImage> createState() =>
      _CyberellePrivateMediaImageState();
}

class _CyberellePrivateMediaImageState
    extends State<CyberellePrivateMediaImage> {
  PrivateMediaResolution? _resolution;
  bool _loading = true;
  bool _didRenew = false;

  @override
  void initState() {
    super.initState();
    _load(forceRefresh: false);
  }

  @override
  void didUpdateWidget(covariant CyberellePrivateMediaImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaId != widget.mediaId ||
        oldWidget.variant != widget.variant) {
      _didRenew = false;
      _load(forceRefresh: false);
    }
  }

  Future<void> _load({required bool forceRefresh}) async {
    setState(() => _loading = true);
    final res = await widget.gateway.resolvePrivateUrl(
      mediaId: widget.mediaId,
      variant: widget.variant,
      forceRefresh: forceRefresh,
    );
    if (!mounted) return;
    if (res.ok &&
        res.expiresAt != null &&
        res.expiresAt!.isBefore(DateTime.now().toUtc()) &&
        !_didRenew) {
      _didRenew = true;
      await _load(forceRefresh: true);
      return;
    }
    setState(() {
      _resolution = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    if (_loading) {
      return AspectRatio(
        aspectRatio: widget.aspectRatio,
        child: NexaryxSkeleton(
          width: double.infinity,
          height: double.infinity,
          radius: widget.borderRadius,
        ),
      );
    }
    final res = _resolution;
    if (res != null && res.ok) {
      return CyberelleNetworkImage(
        url: res.url!,
        aspectRatio: widget.aspectRatio,
        borderRadius: widget.borderRadius,
        unavailableLabel: widget.strings.pubMediaUnavailable,
      );
    }

    final isAuthErr = res?.error == PrivateMediaError.unauthenticated;
    final msg = isAuthErr
        ? widget.strings.pubPrivateMediaLocked
        : widget.strings.pubPrivateMediaDenied;
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.tint,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: p.stroke),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isAuthErr ? Icons.lock_outline_rounded : Icons.gpp_maybe_rounded,
              color: p.gold,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
            ),
            if (!isAuthErr && res?.error == PrivateMediaError.networkError) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _load(forceRefresh: true),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(widget.strings.pubRetry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Testable video controller contract decoupled from platform channels so CI
/// can verify lazy loading, play/pause/mute/scrub/error fallback, and disposal.
abstract class CyberelleVideoSession {
  Future<void> initialize();
  Future<void> play();
  Future<void> pause();
  Future<void> setVolume(double volume);
  Future<void> seekTo(Duration position);
  void addListener(VoidCallback listener);
  void removeListener(VoidCallback listener);
  bool get isInitialized;
  bool get isPlaying;
  bool get isBuffering;
  bool get hasError;
  Duration get duration;
  Duration get position;
  double get volume;
  double get aspectRatio;
  Widget buildView();
  Future<void> dispose();
}

abstract class CyberelleVideoBackend {
  CyberelleVideoSession createNetworkSession(String url);
}

class _PlatformVideoSession implements CyberelleVideoSession {
  _PlatformVideoSession(String url)
      : _controller = VideoPlayerController.networkUrl(Uri.parse(url));

  final VideoPlayerController _controller;

  @override
  Future<void> initialize() => _controller.initialize();

  @override
  Future<void> play() => _controller.play();

  @override
  Future<void> pause() => _controller.pause();

  @override
  Future<void> setVolume(double volume) => _controller.setVolume(volume);

  @override
  Future<void> seekTo(Duration position) => _controller.seekTo(position);

  @override
  void addListener(VoidCallback listener) => _controller.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _controller.removeListener(listener);

  @override
  bool get isInitialized => _controller.value.isInitialized;

  @override
  bool get isPlaying => _controller.value.isPlaying;

  @override
  bool get isBuffering => _controller.value.isBuffering;

  @override
  bool get hasError => _controller.value.hasError;

  @override
  Duration get duration => _controller.value.duration;

  @override
  Duration get position => _controller.value.position;

  @override
  double get volume => _controller.value.volume;

  @override
  double get aspectRatio => _controller.value.aspectRatio > 0
      ? _controller.value.aspectRatio
      : 16 / 9;

  @override
  Widget buildView() => VideoPlayer(_controller);

  @override
  Future<void> dispose() => _controller.dispose();
}

class PlatformVideoBackend implements CyberelleVideoBackend {
  const PlatformVideoBackend();

  @override
  CyberelleVideoSession createNetworkSession(String url) =>
      _PlatformVideoSession(url);
}

/// Lazy-loaded Cloudinary video player. Shows the lightweight poster frame
/// until the user taps Play, handles buffering/codec errors gracefully, and
/// always disposes the underlying native controller on unmount.
class CyberelleVideoPlayer extends StatefulWidget {
  const CyberelleVideoPlayer({
    super.key,
    required this.streamUrl,
    required this.posterUrl,
    required this.strings,
    this.durationSec,
    this.caption,
    this.backend = const PlatformVideoBackend(),
  });

  final String streamUrl;
  final String posterUrl;
  final AppStrings strings;
  final int? durationSec;
  final String? caption;
  final CyberelleVideoBackend backend;

  @override
  State<CyberelleVideoPlayer> createState() => _CyberelleVideoPlayerState();
}

class _CyberelleVideoPlayerState extends State<CyberelleVideoPlayer> {
  CyberelleVideoSession? _session;
  bool _started = false;
  bool _initializing = false;
  bool _failed = false;

  @override
  void dispose() {
    final s = _session;
    if (s != null) {
      s.removeListener(_onSessionTick);
      unawaited(s.dispose());
    }
    super.dispose();
  }

  void _onSessionTick() {
    if (!mounted) return;
    if (_session?.hasError == true && !_failed) {
      setState(() => _failed = true);
      return;
    }
    setState(() {});
  }

  Future<void> _startPlayback() async {
    if (!CloudinaryUrlPolicy.isValidDeliveryUrl(widget.streamUrl)) {
      setState(() {
        _started = true;
        _failed = true;
      });
      return;
    }
    final old = _session;
    if (old != null) {
      old.removeListener(_onSessionTick);
      await old.dispose();
      _session = null;
    }
    if (!mounted) return;
    setState(() {
      _started = true;
      _initializing = true;
      _failed = false;
    });

    final session = widget.backend.createNetworkSession(widget.streamUrl);
    _session = session;
    session.addListener(_onSessionTick);
    try {
      await session.initialize();
      if (!mounted) return;
      if (session.hasError) {
        setState(() {
          _initializing = false;
          _failed = true;
        });
        return;
      }
      await session.play();
      if (mounted) setState(() => _initializing = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _failed = true;
        });
      }
    }
  }

  String _fmtDuration(Duration d) {
    final total = d.inSeconds.clamp(0, 35999);
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = widget.strings;
    final durBadge = (widget.durationSec != null && widget.durationSec! > 0)
        ? _fmtDuration(Duration(seconds: widget.durationSec!))
        : null;

    Widget frame;
    if (!_started) {
      frame = GestureDetector(
        onTap: _startPlayback,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (CloudinaryUrlPolicy.isValidDeliveryUrl(widget.posterUrl))
              CyberelleNetworkImage(
                url: widget.posterUrl,
                aspectRatio: 16 / 9,
                borderRadius: 18,
                fallbackIcon: Icons.videocam_outlined,
              )
            else
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: p.brandGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Colors.black.withValues(alpha: 0.28),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: s.pubVideoPlayLabel,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: p.brandGradient),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 36,
                ),
              ),
            ),
            if (durBadge != null)
              PositionedDirectional(
                bottom: 10,
                end: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      durBadge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    } else if (_failed) {
      frame = AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.tint,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.stroke),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.videocam_off_rounded, color: p.optional, size: 32),
              const SizedBox(height: 8),
              Text(
                s.pubVideoError,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: _startPlayback,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: Text(s.pubRetry),
                  ),
                  if (CloudinaryUrlPolicy.isValidDeliveryUrl(widget.streamUrl))
                    TextButton.icon(
                      onPressed: () =>
                          LinkLauncher.openExternal(widget.streamUrl),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: Text(s.pubVideoOpenExternal),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    } else if (_initializing || _session == null || !_session!.isInitialized) {
      frame = AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.pubVideoLoading,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
            ],
          ),
        ),
      );
    } else {
      final session = _session!;
      final totalMs = session.duration.inMilliseconds.clamp(1, 36000000);
      final posMs = session.position.inMilliseconds.clamp(0, totalMs);
      final muted = session.volume == 0;
      frame = ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          color: Colors.black,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: session.aspectRatio.clamp(0.6, 2.4),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    session.buildView(),
                    if (session.isBuffering)
                      const CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                  ],
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  color: Colors.black.withValues(alpha: 0.86),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: session.isPlaying ? 'Pause' : 'Play',
                        color: Colors.white,
                        iconSize: 22,
                        onPressed: () {
                          if (session.isPlaying) {
                            session.pause();
                          } else {
                            session.play();
                          }
                        },
                        icon: Icon(
                          session.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      Text(
                        _fmtDuration(session.position),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            activeTrackColor: p.gold,
                            inactiveTrackColor: Colors.white24,
                            thumbColor: p.goldBright,
                          ),
                          child: Slider(
                            value: posMs.toDouble(),
                            max: totalMs.toDouble(),
                            onChanged: (v) {
                              session.seekTo(Duration(milliseconds: v.round()));
                            },
                          ),
                        ),
                      ),
                      Text(
                        _fmtDuration(session.duration),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      IconButton(
                        tooltip: muted ? 'Unmute' : 'Mute',
                        color: Colors.white,
                        iconSize: 20,
                        onPressed: () => session.setVolume(muted ? 1.0 : 0.0),
                        icon: Icon(
                          muted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        frame,
        if (widget.caption != null && widget.caption!.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            widget.caption!,
            style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.4),
          ),
        ],
      ],
    );
  }
}

/// Horizontal responsive gallery strip with fullscreen interactive lightbox.
class PostGalleryViewer extends StatelessWidget {
  const PostGalleryViewer({
    super.key,
    required this.items,
    required this.isAr,
    required this.strings,
  });

  final List<PostGalleryItem> items;
  final bool isAr;
  final AppStrings strings;

  void _openLightbox(BuildContext context, int initialIndex) {
    final pageController = PageController(initialPage: initialIndex);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogCtx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            PageView.builder(
              controller: pageController,
              itemCount: items.length,
              itemBuilder: (ctx, i) {
                final item = items[i];
                final url = CloudinaryUrlPolicy.selectGalleryUrl(
                  fullScreen: true,
                  thumb400: item.thumb400,
                  full1200: item.full1200,
                );
                return InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: CyberelleNetworkImage(
                        url: url,
                        semanticLabel: item.alt(isAr),
                        fit: BoxFit.contain,
                        borderRadius: 12,
                        unavailableLabel: strings.pubMediaUnavailable,
                      ),
                    ),
                  ),
                );
              },
            ),
            PositionedDirectional(
              top: 16,
              end: 16,
              child: SafeArea(
                child: IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(pageController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final p = NexaryxPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.collections_outlined, size: 18, color: p.gold),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                strings.pubGalleryTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final thumb = CloudinaryUrlPolicy.selectGalleryUrl(
                fullScreen: false,
                thumb400: item.thumb400,
                full1200: item.full1200,
              );
              return GestureDetector(
                onTap: () => _openLightbox(context, index),
                child: SizedBox(
                  width: 176,
                  child: CyberelleNetworkImage(
                    url: thumb,
                    semanticLabel: item.alt(isAr),
                    aspectRatio: 4 / 3,
                    borderRadius: 14,
                    maxDecodeWidth: 600,
                    unavailableLabel: strings.pubMediaUnavailable,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
