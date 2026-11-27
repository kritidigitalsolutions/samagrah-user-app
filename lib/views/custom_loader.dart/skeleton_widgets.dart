import 'package:flutter/material.dart';
import 'package:samagrah/res/app_colors.dart';

// ─── 1. SHIMMER LOADING ───────────────────────────────────────────────────────
/// A subtle animated shimmer effect with smooth left-to-right highlight.
/// Respects accessibility reduced-motion settings and disposes cleanly.
class ShimmerLoading extends StatefulWidget {
  final Widget child;
  final bool isLoading;
  final Color baseColor;
  final Color highlightColor;
  final Duration duration;

  const ShimmerLoading({
    super.key,
    required this.child,
    this.isLoading = true,
    this.baseColor = const Color(0xFFE2E2E8),
    this.highlightColor = const Color(0xFFF5F5FA),
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (widget.isLoading) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant ShimmerLoading oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading != oldWidget.isLoading) {
      if (widget.isLoading) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading) return widget.child;

    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: const Alignment(-1.0, -0.3),
              end: const Alignment(1.0, 0.3),
              stops: const [0.1, 0.3, 0.5],
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              transform: _SlidingGradientTransform(
                slidePercent: _controller.value,
              ),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform({required this.slidePercent});

  final double slidePercent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(
      bounds.width * (slidePercent * 2 - 1),
      0.0,
      0.0,
    );
  }
}

// ─── 2. SKELETON BOX ──────────────────────────────────────────────────────────
/// Low-contrast neutral placeholder box with configurable dimensions and radius.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final ShapeBorder? shape;
  final Color? color;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 8.0,
    this.shape,
    this.color,
  });

  const SkeletonBox.circle({
    super.key,
    required double size,
    this.color,
  })  : width = size,
        height = size,
        borderRadius = size / 2,
        shape = const CircleBorder();

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? const Color(0xFFE4E4EB);

    if (shape != null) {
      return Container(
        width: width,
        height: height,
        decoration: ShapeDecoration(
          color: effectiveColor,
          shape: shape!,
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

// ─── 3. PRODUCT CARD SKELETON ─────────────────────────────────────────────────
/// Matches the exact layout, aspect ratio, and radius of Samagran's [ProductCard].
class ProductCardSkeleton extends StatelessWidget {
  final double? imageHeight;
  final double? cardWidth;
  final bool isLoading;

  const ProductCardSkeleton({
    super.key,
    this.imageHeight,
    this.cardWidth,
    this.isLoading = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: cardWidth,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEEEEF2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ShimmerLoading(
        isLoading: isLoading,
        child: LayoutBuilder(
        builder: (context, constraints) {
          final isBounded = constraints.hasBoundedHeight;
          final width = constraints.maxWidth;
          final defaultImageHeight = (width.isFinite && width > 0)
              ? (width * 0.90).clamp(90.0, 150.0)
              : 110.0;
          final effectiveImageHeight = imageHeight ?? defaultImageHeight;

          return Column(
            mainAxisSize: isBounded ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image container
              SizedBox(
                height: effectiveImageHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(10),
                        ),
                        child: Container(color: const Color(0xFFEDEDF2)),
                      ),
                    ),
                    // Top-right wishlist icon placeholder
                    const Positioned(
                      top: 6,
                      right: 6,
                      child: SkeletonBox.circle(
                        size: 20,
                        color: Color(0xFFDFDFE5),
                      ),
                    ),
                    // Bottom-right Add button placeholder
                    const Positioned(
                      bottom: 6,
                      right: 6,
                      child: SkeletonBox(
                        width: 48,
                        height: 20,
                        borderRadius: 5,
                        color: Color(0xFFDFDFE5),
                      ),
                    ),
                  ],
                ),
              ),

              // Info container
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 7, 7, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Brand / Tag
                    const SkeletonBox(
                      height: 9,
                      width: 50,
                      borderRadius: 3,
                    ),
                    const SizedBox(height: 5),

                    // Title line 1
                    const SkeletonBox(
                      height: 11,
                      width: double.infinity,
                      borderRadius: 3,
                    ),
                    const SizedBox(height: 4),

                    // Title line 2
                    const SkeletonBox(
                      height: 11,
                      width: 65,
                      borderRadius: 3,
                    ),
                    const SizedBox(height: 6),

                    // Price
                    const SkeletonBox(
                      height: 13,
                      width: 55,
                      borderRadius: 3,
                    ),
                    const SizedBox(height: 4),

                    // Discount
                    const SkeletonBox(
                      height: 9,
                      width: 70,
                      borderRadius: 3,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}

// ─── 4. PRODUCT GRID SKELETON ─────────────────────────────────────────────────
/// Responsive multi-column skeleton grid matching the live catalog grid parameters.
class ProductGridSkeleton extends StatelessWidget {
  final int crossAxisCount;
  final double? childAspectRatio;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics physics;

  const ProductGridSkeleton({
    super.key,
    this.crossAxisCount = 3,
    this.childAspectRatio,
    this.crossAxisSpacing = 6,
    this.mainAxisSpacing = 6,
    this.itemCount = 6,
    this.padding = const EdgeInsets.all(8),
    this.shrinkWrap = true,
    this.physics = const NeverScrollableScrollPhysics(),
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.maybeTextScalerOf(context)?.scale(1.0) ?? 1.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = padding is EdgeInsets
            ? (padding as EdgeInsets).horizontal
            : 16.0;
        final totalSpacing = crossAxisSpacing * (crossAxisCount - 1);
        final cardWidth =
            (constraints.maxWidth - horizontalPadding - totalSpacing) /
                crossAxisCount;
        final imageHeight = cardWidth;
        final dynamicInfoHeight = (120.0 * textScale).clamp(115.0, 160.0);
        final ratio = childAspectRatio ??
            (crossAxisCount == 2
                ? 0.56
                : (cardWidth / (imageHeight + dynamicInfoHeight)));

        return GridView.builder(
          padding: padding,
          shrinkWrap: shrinkWrap,
          physics: physics,
          itemCount: itemCount,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: ratio,
            crossAxisSpacing: crossAxisSpacing,
            mainAxisSpacing: mainAxisSpacing,
          ),
          itemBuilder: (_, index) => ProductCardSkeleton(
            imageHeight: imageHeight,
          ),
        );
      },
    );
  }
}

// ─── 5. PRODUCT LIST SKELETON (VERTICAL) ──────────────────────────────────────
/// Vertical list placeholder with image, title, price, and actions.
class ProductListSkeleton extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;

  const ProductListSkeleton({
    super.key,
    this.itemCount = 5,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      itemCount: itemCount,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const ShimmerLoading(
          child: Row(
            children: [
              SkeletonBox(width: 64, height: 64, borderRadius: 10),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 12, width: 140, borderRadius: 3),
                    SizedBox(height: 6),
                    SkeletonBox(height: 10, width: 90, borderRadius: 3),
                    SizedBox(height: 8),
                    SkeletonBox(height: 14, width: 60, borderRadius: 3),
                  ],
                ),
              ),
              SkeletonBox(width: 48, height: 26, borderRadius: 6),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── 6. NOTIFICATION LIST SKELETON ───────────────────────────────────────────
/// Matches the card layout in [NotificationPage].
class NotificationListSkeleton extends StatelessWidget {
  final int itemCount;

  const NotificationListSkeleton({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(15),
      itemCount: itemCount,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: const ShimmerLoading(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox.circle(size: 44),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 14, width: 180, borderRadius: 4),
                    SizedBox(height: 8),
                    SkeletonBox(height: 11, width: double.infinity, borderRadius: 3),
                    SizedBox(height: 5),
                    SkeletonBox(height: 11, width: 120, borderRadius: 3),
                    SizedBox(height: 8),
                    SkeletonBox(height: 9, width: 70, borderRadius: 3),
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

// ─── 7. WALLET TRANSACTION SKELETON ──────────────────────────────────────────
/// Matches the layout of [_TransactionItem] in [MyWalletScreen].
class WalletTransactionSkeleton extends StatelessWidget {
  final int itemCount;

  const WalletTransactionSkeleton({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: itemCount,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: const ShimmerLoading(
          child: Row(
            children: [
              SkeletonBox(width: 42, height: 42, borderRadius: 12),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 13, width: 140, borderRadius: 3),
                    SizedBox(height: 6),
                    SkeletonBox(height: 10, width: 80, borderRadius: 3),
                  ],
                ),
              ),
              SkeletonBox(height: 14, width: 50, borderRadius: 3),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── 8. PRODUCT DETAILS SKELETON ─────────────────────────────────────────────
/// Matches image gallery, title, pricing, and specs in [ProductDetailsBottomSheet].
class ProductDetailsSkeleton extends StatelessWidget {
  const ProductDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Center drag handle
            Center(
              child: SkeletonBox(width: 40, height: 4, borderRadius: 2),
            ),
            const SizedBox(height: 16),

            // Hero image area
            const SkeletonBox(
              height: 220,
              width: double.infinity,
              borderRadius: 16,
            ),
            const SizedBox(height: 18),

            // Category & Brand
            const SkeletonBox(height: 11, width: 90, borderRadius: 3),
            const SizedBox(height: 8),

            // Title line 1 & 2
            const SkeletonBox(height: 18, width: double.infinity, borderRadius: 4),
            const SizedBox(height: 6),
            const SkeletonBox(height: 18, width: 160, borderRadius: 4),
            const SizedBox(height: 14),

            // Price & discount row
            const Row(
              children: [
                SkeletonBox(height: 20, width: 80, borderRadius: 4),
                SizedBox(width: 10),
                SkeletonBox(height: 14, width: 60, borderRadius: 4),
                SizedBox(width: 10),
                SkeletonBox(height: 14, width: 50, borderRadius: 4),
              ],
            ),
            const SizedBox(height: 20),

            // Action / Add to Cart button
            const SkeletonBox(
              height: 48,
              width: double.infinity,
              borderRadius: 12,
            ),
            const SizedBox(height: 24),

            // Description header & lines
            const SkeletonBox(height: 14, width: 120, borderRadius: 3),
            const SizedBox(height: 10),
            const SkeletonBox(height: 11, width: double.infinity, borderRadius: 3),
            const SizedBox(height: 6),
            const SkeletonBox(height: 11, width: double.infinity, borderRadius: 3),
            const SizedBox(height: 6),
            const SkeletonBox(height: 11, width: 200, borderRadius: 3),
          ],
        ),
      ),
    );
  }
}
