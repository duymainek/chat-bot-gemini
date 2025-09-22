import 'package:flutter/material.dart';

enum ToastType {
  info,
  warning,
  error,
  success,
}

class ToastNotification {
  static OverlayEntry? _currentToast;

  static void show(
    BuildContext context, {
    required String message,
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 3),
    bool showAtBottom = true,
  }) {
    hide();

    // Find the overlay by traversing up the widget tree
    final overlay = _findOverlay(context);
    if (overlay == null) {
      // If no overlay is found, try to show as a SnackBar instead
      _showAsSnackBar(context, message, type);
      return;
    }

    _currentToast = OverlayEntry(
      builder: (context) => ToastWidget(
        message: message,
        type: type,
        showAtBottom: showAtBottom,
        onDismiss: hide,
      ),
    );

    overlay.insert(_currentToast!);

    Future.delayed(duration, () {
      hide();
    });
  }

  static void hide() {
    _currentToast?.remove();
    _currentToast = null;
  }

  /// Find overlay by traversing up the widget tree
  static OverlayState? _findOverlay(BuildContext context) {
    try {
      // First try the direct approach
      return Overlay.maybeOf(context);
    } catch (e) {
      // If that fails, try to find the navigator's overlay
      try {
        final navigator = Navigator.maybeOf(context);
        if (navigator != null) {
          return navigator.overlay;
        }
      } catch (e) {
        // Continue to return null
      }
      return null;
    }
  }

  /// Fallback to showing a SnackBar if overlay is not available
  static void _showAsSnackBar(
      BuildContext context, String message, ToastType type) {
    try {
      final scaffoldMessenger = ScaffoldMessenger.maybeOf(context);
      if (scaffoldMessenger != null) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  _getIconForType(type),
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: _getBackgroundColorForType(type),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      // If all else fails, just print to debug console
      debugPrint('Toast message: $message');
    }
  }

  static IconData _getIconForType(ToastType type) {
    switch (type) {
      case ToastType.info:
        return Icons.info_outline;
      case ToastType.warning:
        return Icons.warning_amber_outlined;
      case ToastType.error:
        return Icons.error_outline;
      case ToastType.success:
        return Icons.check_circle_outline;
    }
  }

  static Color _getBackgroundColorForType(ToastType type) {
    switch (type) {
      case ToastType.info:
        return const Color(0xFF2196F3);
      case ToastType.warning:
        return const Color(0xFFFF9800);
      case ToastType.error:
        return const Color(0xFFF44336);
      case ToastType.success:
        return const Color(0xFF10A37F);
    }
  }
}

class ToastWidget extends StatefulWidget {
  final String message;
  final ToastType type;
  final bool showAtBottom;
  final VoidCallback onDismiss;

  const ToastWidget({
    super.key,
    required this.message,
    required this.type,
    required this.showAtBottom,
    required this.onDismiss,
  });

  @override
  State<ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<ToastWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<double>(
      begin: widget.showAtBottom ? 1.0 : -1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    ));

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Color _getBackgroundColor() {
    switch (widget.type) {
      case ToastType.info:
        return const Color(0xFF2196F3);
      case ToastType.warning:
        return const Color(0xFFFF9800);
      case ToastType.error:
        return const Color(0xFFF44336);
      case ToastType.success:
        return const Color(0xFF10A37F); // ChatGPT green
    }
  }

  IconData _getIcon() {
    switch (widget.type) {
      case ToastType.info:
        return Icons.info_outline;
      case ToastType.warning:
        return Icons.warning_amber_outlined;
      case ToastType.error:
        return Icons.error_outline;
      case ToastType.success:
        return Icons.check_circle_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: widget.showAtBottom ? 100 : null,
      top: widget.showAtBottom ? null : 100,
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _slideAnimation.value * 50),
            child: Opacity(
              opacity: _opacityAnimation.value,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(12),
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _getBackgroundColor(),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getIcon(),
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.message,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: widget.onDismiss,
                        child: const Icon(
                          Icons.close,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
