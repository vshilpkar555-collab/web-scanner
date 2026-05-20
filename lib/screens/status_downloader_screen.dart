import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:shimmer/shimmer.dart';
import 'package:share_plus/share_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:device_info_plus/device_info_plus.dart';

import '../theme/app_theme.dart';
import '../models/downloaded_status.dart';
import '../widgets/status_media_card.dart';
import '../widgets/gradient_button.dart';

class StatusDownloaderScreen extends StatefulWidget {
  const StatusDownloaderScreen({super.key});

  @override
  State<StatusDownloaderScreen> createState() => _StatusDownloaderScreenState();
}

class _StatusDownloaderScreenState extends State<StatusDownloaderScreen>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  List<FileSystemEntity> _statusFiles = [];
  bool _isLoading = false;
  bool _hasPermission = false;
  bool _hasStatuses = false;
  String _selectedFilter = 'All';
  late TabController _tabController;

  final List<String> _filters = ['All', 'Images', 'Videos'];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() => _selectedFilter = _filters[_tabController.index]);
    });
    _checkPermissionsAndLoad();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _checkPermissionsAndLoad() async {
    bool granted = false;
    
    if (Platform.isAndroid) {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      
      if (androidInfo.version.sdkInt >= 33) {
        // Android 13+ requires READ_MEDIA_IMAGES and READ_MEDIA_VIDEO
        var imageStatus = await Permission.photos.status;
        var videoStatus = await Permission.videos.status;

        if (!imageStatus.isGranted) {
          imageStatus = await Permission.photos.request();
        }
        if (!videoStatus.isGranted) {
          videoStatus = await Permission.videos.request();
        }

        granted = imageStatus.isGranted && videoStatus.isGranted;
      } else if (androidInfo.version.sdkInt >= 30) {
        // Android 11-12: use READ_EXTERNAL_STORAGE
        var status = await Permission.storage.status;
        if (!status.isGranted) {
          status = await Permission.storage.request();
        }
        granted = status.isGranted;
      } else {
        // Android 10 and below
        var status = await Permission.storage.status;
        if (!status.isGranted) {
          status = await Permission.storage.request();
        }
        granted = status.isGranted;
      }
    }

    setState(() => _hasPermission = granted);
    if (granted) {
      await _loadStatuses();
    }
  }

  Future<void> _loadStatuses() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 500));

    try {
      final List<FileSystemEntity> files = [];
      final List<String> statusPaths = [
        '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
        '/storage/emulated/0/WhatsApp/Media/.Statuses',
        '/sdcard/WhatsApp/Media/.Statuses',
        '/storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
        '/storage/emulated/0/WhatsApp Business/Media/.Statuses',
      ];

      for (final path in statusPaths) {
        final dir = Directory(path);
        if (await dir.exists()) {
          try {
            final dirFiles = await dir.list().toList();
            files.addAll(dirFiles.where((f) {
              final ext = f.path.split('.').last.toLowerCase();
              return ['jpg', 'jpeg', 'png', 'mp4', 'gif', 'webp'].contains(ext);
            }));
          } catch (e) {
            debugPrint('Error listing directory $path: $e');
          }
        }
      }

      // Sort files by modified date (newest first)
      files.sort((a, b) {
        return b.statSync().modified.compareTo(a.statSync().modified);
      });

      setState(() {
        _statusFiles = files;
        _isLoading = false;
        _hasStatuses = files.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Error loading statuses: $e');
      setState(() => _isLoading = false);
    }
  }

  List<FileSystemEntity> get _filteredFiles {
    if (_selectedFilter == 'Images') {
      return _statusFiles.where((f) {
        final ext = f.path.split('.').last.toLowerCase();
        return ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
      }).toList();
    } else if (_selectedFilter == 'Videos') {
      return _statusFiles
          .where((f) => f.path.toLowerCase().endsWith('.mp4'))
          .toList();
    }
    return _statusFiles;
  }

  Future<void> _downloadStatus(FileSystemEntity file) async {
    try {
      final box = Hive.box<DownloadedStatus>('downloaded_statuses');
      final ext = file.path.split('.').last.toLowerCase();
      final isVideo = ext == 'mp4';
      
      // Use app's internal directory for storing downloaded statuses
      final appDir = await getApplicationDocumentsDirectory();
      final saveDir = Directory('${appDir.path}/WATools');
      if (!await saveDir.exists()) await saveDir.create(recursive: true);
      
      final fileName = 'WA_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final newPath = '${saveDir.path}/$fileName';
      
      await File(file.path).copy(newPath);
      
      final fileSize = await File(file.path).length();
      final downloaded = DownloadedStatus(
        id: const Uuid().v4(),
        filePath: newPath,
        fileName: fileName,
        type: isVideo ? 'video' : 'image',
        downloadedAt: DateTime.now(),
        fileSize: fileSize,
      );
      
      await box.add(downloaded);
      if (mounted) _showSuccessSnackBar('Status saved successfully');
    } catch (e) {
      debugPrint('Download error: $e');
      if (mounted) _showErrorSnackBar('Download failed: $e');
    }
  }

  void _shareStatus(FileSystemEntity file) {
    Share.shareXFiles([XFile(file.path)]);
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle_rounded, color: AppTheme.whatsappGreen, size: 20),
        const SizedBox(width: 8),
        Text(message),
      ]),
      backgroundColor: AppTheme.darkCard,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_rounded, color: AppTheme.errorColor, size: 20),
        const SizedBox(width: 8),
        Flexible(child: Text(message)),
      ]),
      backgroundColor: AppTheme.darkCard,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildFilterTabs(),
            Expanded(
              child: !_hasPermission
                  ? _buildPermissionWidget()
                  : _isLoading
                      ? _buildShimmerGrid()
                      : !_hasStatuses
                          ? _buildEmptyWidget()
                          : _buildStatusGrid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status Downloader',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_filteredFiles.length} statuses available',
                  style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _loadStatuses,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.darkBorder),
              ),
              child: _isLoading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.whatsappGreen))
                  : const Icon(Icons.refresh_rounded, color: Colors.white70, size: 20),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2, end: 0);
  }

  Widget _buildFilterTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(3),
        labelColor: Colors.black,
        unselectedLabelColor: Colors.white54,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        dividerColor: Colors.transparent,
        tabs: [
          Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
            Icon(Icons.grid_view_rounded, size: 16), SizedBox(width: 6), Text('All')])),
          Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
            Icon(Icons.image_rounded, size: 16), SizedBox(width: 6), Text('Images')])),
          Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
            Icon(Icons.videocam_rounded, size: 16), SizedBox(width: 6), Text('Videos')])),
        ],
      ),
    );
  }

  Widget _buildStatusGrid() {
    final files = _filteredFiles;
    return AnimationLimiter(
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.75),
        itemCount: files.length,
        itemBuilder: (context, index) => AnimationConfiguration.staggeredGrid(
          position: index, duration: const Duration(milliseconds: 400), columnCount: 3,
          child: ScaleAnimation(scale: 0.85, child: FadeInAnimation(
            child: StatusMediaCard(
              file: files[index],
              onDownload: () => _downloadStatus(files[index]),
              onShare: () => _shareStatus(files[index]),
            ),
          )),
        ),
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.75),
      itemCount: 9,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: AppTheme.darkCard,
        highlightColor: AppTheme.darkCardHover,
        child: Container(decoration: BoxDecoration(color: AppTheme.darkCard, borderRadius: BorderRadius.circular(12))),
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle, color: AppTheme.darkCard,
              border: Border.all(color: AppTheme.darkBorder)),
            child: Icon(Icons.image_search_rounded, size: 48, color: Colors.white.withOpacity(0.2)),
          ).animate().scale().fadeIn(),
          const SizedBox(height: 20),
          const Text('No Statuses Found',
              style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w600))
              .animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),
          Text('Open WhatsApp and view some statuses\nthen come back and refresh',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13, height: 1.5))
              .animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 24),
          GradientButton(onTap: _loadStatuses, label: 'Refresh Statuses', icon: Icons.refresh_rounded)
              .animate().fadeIn(delay: 400.ms).slideY(begin: 0.3, end: 0),
        ],
      ),
    );
  }

  Widget _buildPermissionWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  AppTheme.warningColor.withOpacity(0.3), AppTheme.warningColor.withOpacity(0.1)]),
                border: Border.all(color: AppTheme.warningColor.withOpacity(0.5))),
              child: const Icon(Icons.folder_off_rounded, size: 48, color: AppTheme.warningColor),
            ).animate().scale().fadeIn(),
            const SizedBox(height: 24),
            const Text('Storage Permission Required',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('We need access to your storage to find WhatsApp statuses.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13, height: 1.6)),
            const SizedBox(height: 24),
            GradientButton(onTap: _checkPermissionsAndLoad, label: 'Grant Permission', icon: Icons.security_rounded),
          ],
        ),
      ),
    );
  }
}
