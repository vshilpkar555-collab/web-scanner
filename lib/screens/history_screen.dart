import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../theme/app_theme.dart';
import '../models/downloaded_status.dart';
import '../widgets/gradient_button.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  String _filter = 'All';
  late TabController _tabController;
  bool _isSelectMode = false;
  final Set<String> _selectedIds = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
            _buildTabs(),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable:
                    Hive.box<DownloadedStatus>('downloaded_statuses').listenable(),
                builder: (context, Box<DownloadedStatus> box, _) {
                  final all = box.values.toList().reversed.toList();
                  final filtered = _getFiltered(all);
                  if (filtered.isEmpty) return _buildEmptyState();
                  return _buildList(filtered);
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isSelectMode
          ? FloatingActionButton.extended(
              onPressed: _deleteSelected,
              backgroundColor: AppTheme.errorColor,
              icon: const Icon(Icons.delete_rounded),
              label: Text('Delete (${_selectedIds.length})'),
            )
          : null,
    );
  }

  List<DownloadedStatus> _getFiltered(List<DownloadedStatus> all) {
    if (_tabController.index == 1) return all.where((s) => s.isImage).toList();
    if (_tabController.index == 2) return all.where((s) => s.isVideo).toList();
    return all;
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Download History',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700),
                ),
                Text('Your saved statuses',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4), fontSize: 12)),
              ],
            ),
          ),
          if (_isSelectMode)
            TextButton(
              onPressed: () {
                setState(() {
                  _isSelectMode = false;
                  _selectedIds.clear();
                });
              },
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.whatsappGreen)),
            )
          else
            GestureDetector(
              onTap: _showClearAllDialog,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.darkBorder),
                ),
                child: const Icon(Icons.delete_sweep_rounded,
                    color: Colors.white54, size: 20),
              ),
            ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (i) => setState(() => _filter = ['All', 'Images', 'Videos'][i]),
        indicator: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(3),
        labelColor: Colors.black,
        unselectedLabelColor: Colors.white54,
        labelStyle:
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        dividerColor: Colors.transparent,
        tabs: [
          const Tab(text: 'All'),
          const Tab(text: 'Images'),
          const Tab(text: 'Videos'),
        ],
      ),
    );
  }

  Widget _buildList(List<DownloadedStatus> items) {
    return AnimationLimiter(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 400),
            child: SlideAnimation(
              verticalOffset: 30,
              child: FadeInAnimation(
                child: _buildHistoryCard(item),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(DownloadedStatus item) {
    final isSelected = _selectedIds.contains(item.id);
    final file = File(item.filePath);
    final exists = file.existsSync();

    return Slidable(
      key: ValueKey(item.id),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.5,
        children: [
          SlidableAction(
            onPressed: (_) => _shareItem(item),
            backgroundColor: AppTheme.accent3,
            foregroundColor: Colors.white,
            icon: Icons.share_rounded,
            label: 'Share',
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12)),
          ),
          SlidableAction(
            onPressed: (_) => _deleteItem(item),
            backgroundColor: AppTheme.errorColor,
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Delete',
            borderRadius: const BorderRadius.only(
                topRight: Radius.circular(12),
                bottomRight: Radius.circular(12)),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: () {
          if (_isSelectMode) {
            setState(() {
              if (isSelected) {
                _selectedIds.remove(item.id);
              } else {
                _selectedIds.add(item.id);
              }
            });
          } else if (exists) {
            OpenFile.open(item.filePath);
          }
        },
        onLongPress: () {
          setState(() {
            _isSelectMode = true;
            _selectedIds.add(item.id);
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.whatsappGreen.withOpacity(0.15)
                : AppTheme.darkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? AppTheme.whatsappGreen.withOpacity(0.5)
                  : AppTheme.darkBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              // Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: exists
                      ? (item.isImage
                          ? Image.file(File(item.filePath),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _placeholderIcon(item))
                          : _videoThumb(item))
                      : _placeholderIcon(item),
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.fileName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _tag(
                          item.isImage ? 'IMAGE' : 'VIDEO',
                          item.isImage ? AppTheme.accent1 : AppTheme.accent3,
                        ),
                        const SizedBox(width: 6),
                        _tag(item.formattedSize, Colors.white38),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded,
                            size: 11,
                            color: Colors.white.withOpacity(0.3)),
                        const SizedBox(width: 4),
                        Text(
                          timeago.format(item.downloadedAt),
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.3),
                              fontSize: 11),
                        ),
                        if (!exists) ...[
                          const SizedBox(width: 8),
                          Text(
                            'File missing',
                            style: TextStyle(
                                color: AppTheme.errorColor.withOpacity(0.7),
                                fontSize: 11),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Actions or Checkbox
              if (_isSelectMode)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppTheme.whatsappGreen
                        : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.whatsappGreen
                          : Colors.white38,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check_rounded,
                          color: Colors.black, size: 14)
                      : null,
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.2),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholderIcon(DownloadedStatus item) {
    return Container(
      color: AppTheme.darkCardHover,
      child: Icon(
        item.isImage ? Icons.image_rounded : Icons.videocam_rounded,
        color: Colors.white24,
        size: 28,
      ),
    );
  }

  Widget _videoThumb(DownloadedStatus item) {
    return Container(
      color: AppTheme.darkCardHover,
      child: const Center(
        child: Icon(Icons.play_circle_rounded,
            color: AppTheme.whatsappGreen, size: 32),
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
            color: color, fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _shareItem(DownloadedStatus item) {
    if (File(item.filePath).existsSync()) {
      Share.shareXFiles([XFile(item.filePath)]);
    }
  }

  Future<void> _deleteItem(DownloadedStatus item) async {
    try {
      final file = File(item.filePath);
      if (await file.exists()) await file.delete();
      await item.delete();
    } catch (_) {
      await item.delete();
    }
  }

  Future<void> _deleteSelected() async {
    final box = Hive.box<DownloadedStatus>('downloaded_statuses');
    final toDelete = box.values
        .where((s) => _selectedIds.contains(s.id))
        .toList();
    for (final item in toDelete) {
      final file = File(item.filePath);
      if (await file.exists()) await file.delete();
      await item.delete();
    }
    setState(() {
      _isSelectMode = false;
      _selectedIds.clear();
    });
  }

  void _showClearAllDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear All History',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'This will remove all history records. The downloaded files may also be deleted.',
          style: TextStyle(color: Colors.white.withOpacity(0.6)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: TextStyle(color: Colors.white.withOpacity(0.5))),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final box = Hive.box<DownloadedStatus>('downloaded_statuses');
              for (final item in box.values) {
                final file = File(item.filePath);
                if (await file.exists()) await file.delete();
              }
              await box.clear();
            },
            child: const Text('Clear All',
                style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle, color: AppTheme.darkCard,
              border: Border.all(color: AppTheme.darkBorder)),
            child: Icon(Icons.history_rounded, size: 48, color: Colors.white.withOpacity(0.2)),
          ).animate().scale().fadeIn(),
          const SizedBox(height: 20),
          const Text('No Downloads Yet',
              style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w600))
              .animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),
          Text('Downloaded statuses will appear here',
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13))
              .animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }
}
