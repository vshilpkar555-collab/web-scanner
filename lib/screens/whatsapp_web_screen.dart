import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../theme/app_theme.dart';
import '../widgets/glassmorphic_app_bar.dart';

class WhatsAppWebScreen extends StatefulWidget {
  const WhatsAppWebScreen({super.key});

  @override
  State<WhatsAppWebScreen> createState() => _WhatsAppWebScreenState();
}

class _WhatsAppWebScreenState extends State<WhatsAppWebScreen>
    with AutomaticKeepAliveClientMixin {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _hasError = false;
  double _loadingProgress = 0;
  bool _canGoBack = false;
  bool _canGoForward = false;
  bool _hasInternet = true;
  String _currentUrl = 'https://web.whatsapp.com';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _initWebView();
  }

  void _checkConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    setState(() => _hasInternet = result != ConnectivityResult.none);

    Connectivity().onConnectivityChanged.listen((result) {
      if (mounted) {
        setState(() => _hasInternet = result != ConnectivityResult.none);
        if (_hasInternet && _hasError) {
          _controller.reload();
        }
      }
    });
  }

  void _initWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/121.0.0.0 Safari/537.36',      )
      ..setBackgroundColor(AppTheme.darkBg)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            setState(() {
              _isLoading = true;
              _hasError = false;
              _currentUrl = url;
            });
          },
          onProgress: (progress) {
            setState(() => _loadingProgress = progress / 100.0);
          },
          onPageFinished: (url) async {
            setState(() {
              _isLoading = false;
              _currentUrl = url;
            });
            final canGoBack = await _controller.canGoBack();
            final canGoForward = await _controller.canGoForward();
            setState(() {
              _canGoBack = canGoBack;
              _canGoForward = canGoForward;
            });
          },
          onWebResourceError: (error) {
            setState(() {
              _isLoading = false;
              _hasError = true;
            });
          },
          onNavigationRequest: (request) {
            // Allow all whatsapp navigation
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse('https://web.whatsapp.com'));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      body: SafeArea(
        child: Column(
          children: [
            // Custom App Bar
            _buildAppBar(isDark),

            // Loading Progress Bar
            if (_isLoading)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: _loadingProgress),
                duration: const Duration(milliseconds: 200),
                builder: (_, value, __) => LinearProgressIndicator(
                  value: value,
                  backgroundColor: Colors.transparent,
                  color: AppTheme.whatsappGreen,
                  minHeight: 2,
                ),
              ),

            // Content
            Expanded(
              child: !_hasInternet
                  ? _buildNoInternetWidget()
                  : _hasError
                      ? _buildErrorWidget()
                      : Stack(
                          children: [
                            WebViewWidget(controller: _controller),
                            if (_isLoading)
                              Container(
                                color: isDark
                                    ? AppTheme.darkBg
                                    : AppTheme.lightBg,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 80,
                                        height: 80,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: AppTheme.primaryGradient,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.whatsappGreen
                                                  .withOpacity(0.3),
                                              blurRadius: 20,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.chat_bubble_rounded,
                                          color: Colors.white,
                                          size: 36,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      const Text(
                                        'Loading WhatsApp Web...',
                                        style: TextStyle(
                                          color: Colors.white54,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
            ),

            // Bottom Navigation Bar
            _buildWebNavBar(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.whatsappLight,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppTheme.darkBorder : Colors.transparent,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.primaryGradient,
            ),
            child: const Icon(
              Icons.chat_bubble_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'WhatsApp Web',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _hasInternet ? 'Connected' : 'No Internet',
                  style: TextStyle(
                    color: _hasInternet
                        ? AppTheme.whatsappGreen
                        : AppTheme.errorColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          _buildIconBtn(
            icon: Icons.refresh_rounded,
            onTap: () => _controller.reload(),
            tooltip: 'Refresh',
          ),
          _buildIconBtn(
            icon: Icons.open_in_browser_rounded,
            onTap: () => _controller.loadRequest(
              Uri.parse('https://web.whatsapp.com'),
            ),
            tooltip: 'Go Home',
          ),
        ],
      ),
    );
  }

  Widget _buildWebNavBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.whatsappLight,
        border: Border(
          top: BorderSide(
            color: isDark ? AppTheme.darkBorder : Colors.transparent,
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavBtn(
            icon: Icons.arrow_back_ios_rounded,
            onTap: _canGoBack ? () => _controller.goBack() : null,
          ),
          _buildNavBtn(
            icon: Icons.arrow_forward_ios_rounded,
            onTap: _canGoForward ? () => _controller.goForward() : null,
          ),
          _buildNavBtn(
            icon: Icons.refresh_rounded,
            onTap: () => _controller.reload(),
          ),
          _buildNavBtn(
            icon: Icons.home_rounded,
            onTap: () => _controller.loadRequest(
              Uri.parse('https://web.whatsapp.com'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconBtn({
    required IconData icon,
    required VoidCallback? onTap,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            color: Colors.white70,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildNavBtn({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(
        icon,
        color: onTap != null ? Colors.white70 : Colors.white24,
        size: 20,
      ),
    );
  }

  Widget _buildNoInternetWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 80,
            color: Colors.white.withOpacity(0.2),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Internet Connection',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please check your network and try again',
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _checkConnectivity,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 80,
            color: AppTheme.errorColor.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'Failed to Load',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
