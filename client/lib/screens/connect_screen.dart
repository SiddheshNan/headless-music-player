import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../providers/player_providers.dart';
import '../widgets/brand_logo.dart';
import '../widgets/qr_scanner_sheet.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({super.key});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  late final TextEditingController _urlController;
  bool _connecting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final recent = ref.read(serverConfigProvider).recentUrls;
    _urlController = TextEditingController(text: recent.isNotEmpty ? recent.first : '');
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _submit([String? overrideUrl]) async {
    final target = (overrideUrl ?? _urlController.text).trim();
    if (target.isEmpty || _connecting) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _connecting = true;
      _error = null;
    });

    final err = await ref.read(playerControllerProvider.notifier).connectToServer(target);
    if (!mounted) return;
    setState(() {
      _connecting = false;
      _error = err;
    });
  }

  Future<void> _scanQr() async {
    if (_connecting) return;
    final scannedUrl = await showQrScannerSheet(context);
    if (!mounted || scannedUrl == null) return;
    _urlController.text = scannedUrl;
    await _submit(scannedUrl);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final config = ref.watch(serverConfigProvider);

    return FScaffold(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      const BrandLogo(size: 56),
                      const SizedBox(height: 16),
                      Text(
                        'Headless Player',
                        style: typography.display.xl2.copyWith(
                          color: colors.foreground,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Connect to your music player on the local network.',
                        textAlign: TextAlign.center,
                        style: typography.body.sm.copyWith(color: colors.mutedForeground),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  FCard(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FTextField(
                            control: FTextFieldControl.managed(controller: _urlController),
                            label: const Text('Player address'),
                            hint: '192.168.1.42:8000 or player.local',
                            description: const Text('Port 8000 is added automatically if omitted.'),
                            keyboardType: TextInputType.url,
                            textInputAction: .go,
                            autocorrect: false,
                            enabled: !_connecting,
                            onSubmit: (_) => _submit(),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            FAlert(
                              variant: FAlertVariant.destructive,
                              icon: const Icon(FLucideIcons.circleAlert, size: 16),
                              title: const Text('Unable to connect'),
                              subtitle: Text(_error!),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: FButton(
                                  onPress: _connecting ? null : () => _submit(),
                                  prefix: _connecting
                                      ? const SizedBox.square(
                                          dimension: 16,
                                          child: FCircularProgress(),
                                        )
                                      : const Icon(FLucideIcons.radio, size: 16),
                                  child: Text(_connecting ? 'Connecting…' : 'Connect'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              FButton(
                                variant: FButtonVariant.outline,
                                onPress: _connecting ? null : _scanQr,
                                prefix: const Icon(FLucideIcons.qrCode, size: 16),
                                child: const Text('Scan QR'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (config.recentUrls.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      'RECENT PLAYERS',
                      style: typography.body.xs.copyWith(
                        color: colors.mutedForeground,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FItemGroup(
                      children: [
                        for (final url in config.recentUrls)
                          FItem(
                            prefix: Icon(FLucideIcons.server, size: 16, color: colors.primary),
                            title: Text(url.replaceFirst(RegExp('^https?://'), '')),
                            suffix: FButton.icon(
                              variant: FButtonVariant.ghost,
                              size: FButtonSizeVariant.xs,
                              onPress: _connecting
                                  ? null
                                  : () => ref.read(serverConfigProvider.notifier).removeRecentUrl(url),
                              child: Icon(FLucideIcons.x, size: 14, color: colors.mutedForeground),
                            ),
                            onPress: _connecting
                                ? null
                                : () {
                                    _urlController.text = url;
                                    _submit(url);
                                  },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
