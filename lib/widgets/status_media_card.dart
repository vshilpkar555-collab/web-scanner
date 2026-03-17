import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../screens/media_view_screen.dart';

class StatusMediaCard extends StatefulWidget {
  final FileSystemEntity file;
  final VoidCallback onDownload;
  final VoidCallback onShare;

  const StatusMediaCard({
    super.key,
    required this.file,
    required this.onDownload,
    required this.onShare,
  });

  @override
  State<StatusMediaCard> createState() => _StatusMediaCardState();
}

class _StatusMediaCardState extends State<StatusMediaCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _hoverController;
  late Animation<double> _hoverAnim;
  bool _isHovered = false;
  bool _isDownloading = false;

  bool get _isVideo =>
      widget.file.path.toLowerCase().endsWith('.mp4');

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _hoverAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  void _viewMedia() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MediaViewScreen(
          file: widget.file,
          onDownload: widget.onDownload,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _viewMedia,
      onTapDown: (_) {
        setState(() => _isHovered = true);
        _hoverController.forward();
      },
      onTapUp: (_) {
        setState(() => _isHovered = false);
        _hoverController.reverse();
      },
      onTapCancel: () {
        setState(() => _isHovered = false);
        _hoverController.reverse();
      },
      child: AnimatedBuilder(
        animation: _hoverAnim,
        builder: (context, child) {
          return Transform.scale(
            scale: 1.0 - (_hoverAnim.value * 0.05),
            child: child,
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Media preview
              _buildMediaPreview(),

              // Gradient overlay at bottom
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 60,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.7),
                      ],
                    ),
                  ),
                ),
              ),

              // Video badge
              if (_isVideo)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.videocam_rounded,
                            color: Colors.white, size: 10),
                        SizedBox(width: 3),
                        Text(
                          'VIDEO',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),

              // Action buttons
              Positioned(
                bottom: 6,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _actionBtn(
                      icon: _isDownloading
                          ? Icons.hourglass_empty_rounded
                          : Icons.download_rounded,
                      color: AppTheme.whatsappGreen,
                      onTap: () async {
                        setState(() => _isDownloading = true);
                        await Future.delayed(
                            const Duration(milliseconds: 100));
                        widget.onDownload();
                        await Future.delayed(
                            const Duration(milliseconds: 1500));
                        if (mounted) {
                          setState(() => _isDownloading = false);
                        }
                      },
                    ),
                    _actionBtn(
                      icon: Icons.share_rounded,
                      color: AppTheme.accent3,
                      onTap: widget.onShare,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaPreview() {
    if (_isVideo) {
      return Container(
        color: AppTheme.darkCard,
        child: const Center(
          child: Icon(
            Icons.play_circle_rounded,
            color: AppTheme.whatsappGreen,
            size: 40,
          ),
        ),
      );
    }

    return Image.file(
      File(widget.file.path),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: AppTheme.darkCard,
        child: Center(
          child: Icon(
            Icons.broken_image_rounded,
            color: Colors.white.withOpacity(0.2),
            size: 28,
          ),
        ),
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withOpacity(0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              blurRadius: 6,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }
}
