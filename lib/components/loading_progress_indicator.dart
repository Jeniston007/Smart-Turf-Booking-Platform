import 'package:flutter/material.dart';
import 'dart:ui';

class LoadingProgressIndicator extends StatefulWidget {
  final String? assetPath;
  final double preferredSize;
  final double minSize;
  final EdgeInsets padding;

  const LoadingProgressIndicator({
    super.key,
    this.assetPath,
    this.preferredSize = 100.0,
    this.minSize = 20.0,
    this.padding = const EdgeInsets.all(16.0),
  });

  @override
  State<LoadingProgressIndicator> createState() =>
      _LoadingProgressIndicatorState();
}

class _LoadingProgressIndicatorState extends State<LoadingProgressIndicator>
    with TickerProviderStateMixin {
  late AnimationController _blurController;
  late AnimationController _scaleController;

  late Animation<double> _blurAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Blur and opacity controller
    _blurController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // Scale controller
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // Blur animation (0 to 8 blur radius)
    _blurAnimation = Tween<double>(
      begin: 0.0,
      end: 8.0,
    ).animate(CurvedAnimation(
      parent: _blurController,
      curve: Curves.easeInOut,
    ));

    // Opacity animation
    _opacityAnimation = Tween<double>(
      begin: 1.0,
      end: 0.3,
    ).animate(CurvedAnimation(
      parent: _blurController,
      curve: Curves.easeInOut,
    ));

    // Scale animation
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.15,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeInOut,
    ));

    _startAnimations();
  }

  void _startAnimations() {
    _blurController.repeat(reverse: true);
    _scaleController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _blurController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  double _calculateAdaptiveSize(BoxConstraints constraints) {
    // Calculate available space considering padding and scale animation
    final availableWidth = constraints.maxWidth - (widget.padding.horizontal);
    final availableHeight = constraints.maxHeight - (widget.padding.vertical);
    
    // Consider the maximum scale factor (1.15) to ensure it fits even when scaled
    final maxScaleFactor = 1.15;
    final availableSize = (availableWidth < availableHeight ? availableWidth : availableHeight) / maxScaleFactor;
    
    // Try to use preferred size (100), but shrink if needed
    if (availableSize >= widget.preferredSize) {
      return widget.preferredSize;
    } else {
      // Shrink to fit, but not smaller than minSize
      return (availableSize).clamp(widget.minSize, widget.preferredSize);
    }
  }

  double _getAdaptiveBlur(double actualSize) {
    // Scale blur based on actual size compared to preferred size
    final ratio = actualSize / widget.preferredSize;
    return (8.0 * ratio).clamp(1.0, 8.0);
  }

  double _getAdaptiveBorderRadius(double actualSize) {
    final ratio = actualSize / widget.preferredSize;
    return 12.0 * ratio;
  }

  double _getAdaptiveBlurRadius(double actualSize) {
    final ratio = actualSize / widget.preferredSize;
    return 20.0 * ratio;
  }

  double _getAdaptiveOffsetY(double actualSize) {
    final ratio = actualSize / widget.preferredSize;
    return 8.0 * ratio;
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final adaptiveSize = _calculateAdaptiveSize(constraints);
          final adaptiveBlurMax = _getAdaptiveBlur(adaptiveSize);
          final adaptiveBorderRadius = _getAdaptiveBorderRadius(adaptiveSize);
          final adaptiveBlurRadius = _getAdaptiveBlurRadius(adaptiveSize);
          final adaptiveOffsetY = _getAdaptiveOffsetY(adaptiveSize);

          return Padding(
            padding: widget.padding,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated logo with blur effect
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _blurController,
                    _scaleController,
                  ]),
                  builder: (context, child) {
                    // Create dynamic blur animation based on adaptive size
                    final currentBlur = adaptiveBlurMax * (_blurAnimation.value / 8.0);
                    
                    return Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Opacity(
                        opacity: _opacityAnimation.value,
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: currentBlur,
                            sigmaY: currentBlur,
                          ),
                          child: Container(
                            width: adaptiveSize,
                            height: adaptiveSize,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(adaptiveBorderRadius),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: adaptiveBlurRadius,
                                  offset: Offset(0, adaptiveOffsetY),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(adaptiveBorderRadius),
                              child: widget.assetPath != null
                                  ? Image.asset(
                                      widget.assetPath!,
                                      fit: BoxFit.contain,
                                      width: adaptiveSize,
                                      height: adaptiveSize,
                                    )
                                  : Image.asset(
                                      'assets/loading_asset.png',
                                      fit: BoxFit.contain,
                                      width: adaptiveSize,
                                      height: adaptiveSize,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}