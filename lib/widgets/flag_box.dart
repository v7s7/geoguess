import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shows a flag letterboxed into a frame of a fixed shape.
///
/// Flags are bundled with the app (assets/flags, ~0.43 MB for all 249), so this
/// paints from disk with no network, no spinner and no first-load flicker. The
/// [url] fallback only runs if an asset is genuinely missing — e.g. a country
/// added to the data file before its image was fetched.
///
/// ## Why the frame has a fixed ratio
///
/// The source images are all 320px wide but their heights run from 126px
/// (Qatar, 2.5:1) to 390px (Nepal, taller than it is wide). Painting them into
/// a full-width box meant the frame stayed put while the flag inside it landed
/// at a different width on every question — Qatar spanning the full card,
/// Nepal a narrow strip down the middle. Sizing the frame itself to
/// [aspectRatio] gives every flag the same footprint on every screen.
///
/// [BoxFit.contain] is deliberate: cropping to fill the frame would cut off the
/// detail that tells one flag from another, which is the entire game. Flags
/// that do not match the frame keep a small neutral margin instead.
class FlagBox extends StatelessWidget {
  const FlagBox({
    super.key,
    this.asset,
    this.url,
    this.height = 200,
    this.width,
    this.aspectRatio = flagFrameRatio,
    this.semanticLabel,
  }) : assert(asset != null || url != null, 'need an asset or a url');

  /// Square. Every flag gets the same footprint whatever its own shape, which
  /// is the point — the set runs from 2.5:1 (Qatar) to 0.82:1 (Nepal), so
  /// anything shape-following makes the flag jump between questions.
  ///
  /// The trade is letterboxing: most flags are wider than they are tall (109 of
  /// 249 are 3:2 and 77 more are 2:1), so in a square frame they use roughly
  /// half to two thirds of the height and sit in a neutral margin. Set this to
  /// `3 / 2` to trade the uniform square for tighter margins on that majority.
  static const double flagFrameRatio = 1;

  final String? asset;
  final String? url;

  /// Frame height. [width] is derived from it via [aspectRatio] unless an
  /// explicit [width] is given.
  final double height;

  /// Overrides the derived width. Set this only for thumbnails that have to sit
  /// in a layout of their own; the main flag on each screen should stay on the
  /// shared ratio so the sizes agree across screens.
  final double? width;

  final double aspectRatio;

  /// What a screen reader announces for this flag.
  ///
  /// Leave it null during a question. VoiceOver reading out "Flag of Japan"
  /// while the player is being asked to name it would hand over the answer, so
  /// the quiz screens pass a neutral phrase and only the Learn and result
  /// screens name the country.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // An explicit width means the caller is placing an exact box (thumbnails).
    if (width != null) {
      return _labelled(
        SizedBox(height: height, width: width, child: _frame(context)),
      );
    }
    // An unbounded height means the caller is filling a slot it already sized —
    // a grid cell, say. Keep the frame's shape and centre it in that slot.
    if (!height.isFinite) {
      return _labelled(
        Center(
          child: AspectRatio(aspectRatio: aspectRatio, child: _frame(context)),
        ),
      );
    }
    // The frame is returned at its natural size rather than centred, so the
    // shadow and clip a caller wraps around it hug the flag instead of
    // stretching to the full column width behind it.
    return _labelled(
      SizedBox(
        height: height,
        width: height * aspectRatio,
        child: _frame(context),
      ),
    );
  }

  /// Announces the flag as a single image to a screen reader instead of the
  /// nothing it got before. Without a label the node is dropped entirely, which
  /// is why this returns the child untouched rather than an empty Semantics.
  Widget _labelled(Widget child) {
    final label = semanticLabel;
    if (label == null) return child;
    return Semantics(
      label: label,
      image: true,
      excludeSemantics: true,
      child: child,
    );
  }

  Widget _frame(BuildContext context) {
    // Thumbnails have no room to give away to a margin.
    final inset = height.isFinite && height < 80 ? 2.0 : 6.0;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(inset),
      child: _image(),
    );
  }

  Widget _image() {
    final assetPath = asset;
    if (assetPath != null) {
      return Image.asset(
        assetPath,
        fit: BoxFit.contain,
        // Falls back to the CDN rather than showing a broken box if the bundle
        // is ever out of step with the country list.
        errorBuilder: (context, _, __) =>
            url == null ? _broken() : _network(url!),
      );
    }
    return _network(url!);
  }

  Widget _network(String imageUrl) => CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.contain,
        placeholder: (context, _) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (context, _, __) => _broken(),
      );

  Widget _broken() => const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.grey, size: 40),
      );
}
