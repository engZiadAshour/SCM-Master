import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Viewfinder overlay for the live inspection camera session. Paints a
/// guidance frame over the [CameraController] preview (see
/// LiveInspectionScreen) and hosts session controls: close, flash toggle,
/// record start/stop, and an optional gallery shortcut.
///
/// The frame is sized relative to its own constraints, so it works both
/// full-screen and inside a preview card. [onGalleryPressed] may be null to
/// hide the gallery shortcut (e.g. while recording).
class SmartCameraOverlayWidget extends StatelessWidget {
  const SmartCameraOverlayWidget({
    super.key,
    required this.onCapturePressed,
    required this.onToggleFlash,
    required this.isFlashOn,
    this.onGalleryPressed,
    this.isRecording = false,
    this.guidanceText,
  });

  final VoidCallback onCapturePressed;
  final VoidCallback? onGalleryPressed;
  final VoidCallback onToggleFlash;
  final bool isFlashOn;

  /// While true the capture button becomes a stop button with danger accent.
  final bool isRecording;
  final String? guidanceText;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth * .78;
              final height = width * 1.05;
              return CustomPaint(
                painter: _FramePainter(
                  width: width,
                  height: height,
                  guidanceText: guidanceText,
                ),
              );
            },
          ),
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
              IconButton(
                onPressed: onToggleFlash,
                icon: Icon(
                  isFlashOn ? Icons.flash_on : Icons.flash_off,
                  color: isFlashOn ? Colors.amber : Colors.white,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 28,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (onGalleryPressed != null)
                IconButton.filledTonal(
                  onPressed: onGalleryPressed,
                  icon: const Icon(Icons.photo_library_outlined),
                )
              else
                const SizedBox(width: 48),
              GestureDetector(
                onTap: onCapturePressed,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRecording ? AppColors.danger : AppColors.primary,
                    border: Border.all(
                      color: isRecording ? AppColors.dangerBg : Colors.white,
                      width: 4,
                    ),
                  ),
                  child: Icon(
                    isRecording ? Icons.stop_rounded : Icons.camera_alt,
                    color: Colors.white,
                    size: isRecording ? 34 : 30,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
      ],
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter({
    required this.width,
    required this.height,
    required this.guidanceText,
  });

  final double width;
  final double height;
  final String? guidanceText;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: width.clamp(80.0, size.width),
      height: height.clamp(84.0, size.height),
    );

    // Semi-transparent overlay outside the frame.
    final overlay = Paint()..color = Colors.black.withValues(alpha: 0.58);
    final full = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(20)));
    canvas.drawPath(
        Path.combine(PathOperation.difference, full, hole), overlay);

    // Frame border.
    final border = Paint()
      ..color = AppColors.mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, const Radius.circular(20)),
      border,
    );

    // Guidance text at the bottom of the frame.
    final text = TextPainter(
      text: TextSpan(
        text: guidanceText ?? 'ضع العينة كاملة داخل الإطار وتأكد من وضوح السطح',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: (width - 24).clamp(40.0, double.infinity));
    text.paint(
        canvas, Offset(frame.left + 12, frame.bottom - text.height - 14));
  }

  @override
  bool shouldRepaint(covariant _FramePainter oldDelegate) =>
      oldDelegate.width != width ||
      oldDelegate.height != height ||
      oldDelegate.guidanceText != guidanceText;
}
