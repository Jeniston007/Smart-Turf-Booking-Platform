import 'package:flutter/material.dart';
import 'dart:ui';

class LoadingService {
  static final LoadingService _instance = LoadingService._internal();
  factory LoadingService() => _instance;
  LoadingService._internal();

  OverlayEntry? _overlayEntry;
  bool _isShowing = false;
  BuildContext? _context;
  _LoadingServiceState? _loadingState;

  void setContext(BuildContext context) {
    _context = context;
  }

  void showLoading({String message = 'Finding your location...'}) {
    if (_isShowing || _context == null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => Material(
        color: Colors.transparent,
        child: _LoadingServiceContent(
          message: message,
          onStateCreated: (state) => _loadingState = state,
        ),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final overlay = Overlay.of(_context!);
      overlay.insert(_overlayEntry!);
      _isShowing = true;
        });
  }

  void hideLoading() {
    if (_isShowing) {
      _loadingState?.dispose();
      _overlayEntry?.remove();
      _overlayEntry = null;
      _isShowing = false;
      _loadingState = null;
    }
  }

  bool get isLoading => _isShowing;
}

class _LoadingServiceContent extends StatefulWidget {
  final String message;
  final Function(_LoadingServiceState) onStateCreated;

  const _LoadingServiceContent({
    required this.message,
    required this.onStateCreated,
  });
  
  get widget => null;

  @override
  _LoadingServiceState createState() {
    final state = _LoadingServiceState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onStateCreated(state);
    });
    return state;
  }
}

class _LoadingServiceState extends State<_LoadingServiceContent>
    with TickerProviderStateMixin {
  late AnimationController _blurController;
  late AnimationController _scaleController;

  late Animation<double> _blurAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;

  final double preferredSize = 60.0;
  final double minSize = 40.0;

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

  double _getAdaptiveBlur(double actualSize) {
    final ratio = actualSize / preferredSize;
    return (8.0 * ratio).clamp(1.0, 8.0);
  }

  double _getAdaptiveBorderRadius(double actualSize) {
    final ratio = actualSize / preferredSize;
    return 12.0 * ratio;
  }

  double _getAdaptiveBlurRadius(double actualSize) {
    final ratio = actualSize / preferredSize;
    return 20.0 * ratio;
  }

  double _getAdaptiveOffsetY(double actualSize) {
    final ratio = actualSize / preferredSize;
    return 8.0 * ratio;
  }

  @override
  Widget build(BuildContext context) {
    final adaptiveSize = preferredSize;
    final adaptiveBlurMax = _getAdaptiveBlur(adaptiveSize);
    final adaptiveBorderRadius = _getAdaptiveBorderRadius(adaptiveSize);
    final adaptiveBlurRadius = _getAdaptiveBlurRadius(adaptiveSize);
    final adaptiveOffsetY = _getAdaptiveOffsetY(adaptiveSize);

    return Stack(
      children: [
        // Semi-transparent background
        Container(
          color: Colors.black.withOpacity(0.4),
        ),
        // Centered loading indicator
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated logo with blur effect (cloned from LoadingProgressIndicator)
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _blurController,
                    _scaleController,
                  ]),
                  builder: (context, child) {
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
                              child: _buildLoadingContent(),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  widget.message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    // Updated to use theme color scheme
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingContent() {
    // You can replace this with your actual loading asset
    // For now, using a simple placeholder with theme colors
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_getAdaptiveBorderRadius(preferredSize)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primaryContainer,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.hourglass_bottom,
          color: Theme.of(context).colorScheme.onPrimary,
          size: preferredSize * 0.5,
        ),
      ),
    );
  }
}