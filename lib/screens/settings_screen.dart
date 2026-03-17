import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../main.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with AutomaticKeepAliveClientMixin {
  bool _autoSave = false;
  bool _notifications = true;
  String _version = '2.0.0';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Settings',
                style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(gradient: AppTheme.primaryGradient, borderRadius: BorderRadius.circular(20)),
                child: const Text('PRO', style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1))),
            ]).animate().fadeIn(),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppTheme.darkGradientCard,
              child: Row(children: [
                Container(width: 60, height: 60,
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppTheme.primaryGradient),
                  child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 28)),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('WA Tools Pro', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('WhatsApp Web & Status Downloader',
                    style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                ])),
              ]),
            ).animate().fadeIn(delay: 100.ms),
            const SizedBox(height: 24),
            _section('Appearance', [
              _toggleTile(icon: Icons.dark_mode_rounded, iconColor: AppTheme.accent3,
                title: 'Dark Mode', subtitle: 'Switch theme',
                value: isDark, onChanged: (_) => WhatsAppToolsApp.of(context)?.toggleTheme()),
            ]),
            const SizedBox(height: 16),
            _section('Downloads', [
              _toggleTile(icon: Icons.save_alt_rounded, iconColor: AppTheme.whatsappGreen,
                title: 'Auto Save', subtitle: 'Save statuses automatically',
                value: _autoSave, onChanged: (v) => setState(() => _autoSave = v)),
              Divider(height: 1, color: AppTheme.darkBorder, indent: 68),
              _navTile(icon: Icons.folder_rounded, iconColor: AppTheme.warningColor,
                title: 'Save Location', subtitle: 'Downloads/WATools', onTap: () {}),
            ]),
            const SizedBox(height: 16),
            _section('Notifications', [
              _toggleTile(icon: Icons.notifications_rounded, iconColor: AppTheme.accent2,
                title: 'Download Notifications', subtitle: 'Show when download completes',
                value: _notifications, onChanged: (v) => setState(() => _notifications = v)),
            ]),
            const SizedBox(height: 16),
            _section('About', [
              _navTile(icon: Icons.info_outline_rounded, iconColor: Colors.white54,
                title: 'Version', subtitle: 'v$_version', onTap: () {}),
              Divider(height: 1, color: AppTheme.darkBorder, indent: 68),
              _navTile(icon: Icons.star_rounded, iconColor: AppTheme.warningColor,
                title: 'Rate App', subtitle: 'Like the app? Give us 5 stars!', onTap: () {}),
              Divider(height: 1, color: AppTheme.darkBorder, indent: 68),
              _navTile(icon: Icons.share_rounded, iconColor: AppTheme.accent1,
                title: 'Share App', subtitle: 'Share with friends', onTap: () {}),
            ]),
            const SizedBox(height: 32),
            Center(child: Column(children: [
              Container(width: 48, height: 48,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppTheme.primaryGradient),
                child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 22)),
              const SizedBox(height: 10),
              const Text('WA Tools Pro', style: TextStyle(color: Colors.white54, fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('v$_version • Made with heart', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 12)),
            ]).animate().fadeIn(delay: 400.ms)),
          ]),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(title.toUpperCase(), style: TextStyle(
          color: AppTheme.whatsappGreen.withOpacity(0.8), fontSize: 11,
          fontWeight: FontWeight.w700, letterSpacing: 1.5)),
      ),
      Container(
        decoration: BoxDecoration(color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.darkBorder)),
        child: Column(children: children),
      ),
    ]).animate().fadeIn().slideX(begin: 0.05, end: 0);
  }

  Widget _toggleTile({required IconData icon, required Color iconColor,
    required String title, required String subtitle,
    required bool value, required ValueChanged<bool> onChanged}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: _iconBox(icon, iconColor),
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
      trailing: Switch.adaptive(value: value, onChanged: onChanged,
        activeColor: AppTheme.whatsappGreen, inactiveTrackColor: AppTheme.darkBorder),
    );
  }

  Widget _navTile({required IconData icon, required Color iconColor,
    required String title, required String subtitle, required VoidCallback onTap}) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: _iconBox(icon, iconColor),
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
      trailing: Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.2), size: 18),
    );
  }

  Widget _iconBox(IconData icon, Color color) {
    return Container(
      width: 38, height: 38,
      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: color, size: 18),
    );
  }
}
