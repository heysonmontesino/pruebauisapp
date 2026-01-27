import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';

import '../../../common/presentation/widgets/app_back_button.dart';
import '../../domain/group.dart';
import '../controllers/groups_controller.dart';

class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  final _codeController = TextEditingController();
  bool _isJoining = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(groupsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Mis grupos'),
        actions: [
          IconButton(
            onPressed:
                () =>
                    ref.read(groupsControllerProvider.notifier).refreshGroups(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh:
            () => ref.read(groupsControllerProvider.notifier).refreshGroups(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Unirme a un grupo',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _codeController,
              decoration: const InputDecoration(
                labelText: 'Código de invitación',
                hintText: 'Ej: AB12CD34',
              ),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _isJoining ? null : _submitCode,
                    child:
                        _isJoining
                            ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : const Text('Unirme'),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: _openQrScanner,
                  icon: const Icon(Icons.qr_code_scanner),
                  tooltip: 'Escanear QR',
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Mis grupos activos',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            groupsAsync.when(
              loading:
                  () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
              error:
                  (error, _) => _ErrorState(
                    message: error.toString(),
                    onRetry:
                        () =>
                            ref
                                .read(groupsControllerProvider.notifier)
                                .refreshGroups(),
                  ),
              data: (groups) {
                if (groups.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'Aún no perteneces a ningún grupo. Usa un código o QR para unirte.',
                      ),
                    ),
                  );
                }
                return Column(
                  children:
                      groups.map((group) => _GroupCard(group: group)).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitCode() async {
    final code = _codeController.text.trim();
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un código válido.')),
      );
      return;
    }
    setState(() => _isJoining = true);
    try {
      await ref
          .read(groupsControllerProvider.notifier)
          .joinByCode(code.toUpperCase());
      _codeController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Te uniste al grupo correctamente.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Future<void> _openQrScanner() async {
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _QrScannerSheet(),
    );
    if (code != null) {
      _codeController.text = code;
      await _submitCode();
    }
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final UserGroup group;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        title: Text(
          group.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(group.subject ?? 'Sin materia asignada'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Estudiantes'),
            Text(
              group.studentCount.toString(),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    );
  }
}

class _QrScannerSheet extends StatefulWidget {
  const _QrScannerSheet();

  @override
  State<_QrScannerSheet> createState() => _QrScannerSheetState();
}

class _QrScannerSheetState extends State<_QrScannerSheet> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? _controller;
  bool _hasResult = false;

  @override
  void reassemble() {
    super.reassemble();
    if (Platform.isAndroid) {
      _controller?.pauseCamera();
    }
    _controller?.resumeCamera();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Escanea el código QR del grupo',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 280,
              child: QRView(
                key: qrKey,
                onQRViewCreated: _onQrCreated,
                overlay: QrScannerOverlayShape(
                  borderColor: Theme.of(context).colorScheme.primary,
                  borderWidth: 8,
                  borderRadius: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      ),
    );
  }

  void _onQrCreated(QRViewController controller) {
    _controller = controller;
    controller.scannedDataStream.listen((event) {
      if (_hasResult) return;
      final code = event.code ?? '';
      if (code.isEmpty) return;
      _hasResult = true;
      final uri = Uri.tryParse(code);
      if (!mounted) return;
      if (uri != null && uri.queryParameters['code'] != null) {
        Navigator.of(context).pop(uri.queryParameters['code']);
      } else {
        Navigator.of(context).pop(code);
      }
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
