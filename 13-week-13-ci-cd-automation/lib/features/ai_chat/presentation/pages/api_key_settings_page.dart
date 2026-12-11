import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/ai_chat_providers.dart';
import '../../ai_chat_constants.dart';

class ApiKeySettingsPage extends ConsumerStatefulWidget {
  const ApiKeySettingsPage({super.key});

  @override
  ConsumerState<ApiKeySettingsPage> createState() => _ApiKeySettingsPageState();
}

class _ApiKeySettingsPageState extends ConsumerState<ApiKeySettingsPage> {
  final _keyController = TextEditingController();
  bool _obscureText = true;
  String? _currentKeyPreview;
  bool _isLoadingPreview = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentKey();
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentKey() async {
    final store = ref.read(apiKeyStoreProvider);
    final key = await store.readApiKey();
    if (mounted) {
      setState(() {
        if (key != null && key.isNotEmpty) {
          final last4 = key.length > 4 ? key.substring(key.length - 4) : key;
          _currentKeyPreview = '••••$last4';
        } else {
          _currentKeyPreview = null;
        }
        _isLoadingPreview = false;
      });
    }
  }

  Future<void> _handleSave() async {
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API Key tidak boleh kosong')),
      );
      return;
    }

    await ref.read(apiKeyStatusProvider.notifier).saveApiKey(key);
    await _loadCurrentKey();
    _keyController.clear();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API Key Gemini berhasil disimpan!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus API Key?'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus API Key Gemini? Anda tidak akan dapat menggunakan fitur AI Chat hingga memasukkan kunci baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(apiKeyStatusProvider.notifier).removeApiKey();
      await _loadCurrentKey();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('API Key Gemini telah dihapus')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyStatus = ref.watch(apiKeyStatusProvider);
    final hasKey = keyStatus.value ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Gemini API')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.primaryContainer.withAlpha(80),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Tentang Gemini API Key',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Fitur AI Chat menggunakan model Google Gemini ($kGeminiModel). '
                    'API Key Anda disimpan secara aman di perangkat menggunakan Secure Storage '
                    'dan dikirim langsung ke server Google via header x-goog-api-key.',
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Dapatkan kunci gratis Anda di: ai.google.dev / Google AI Studio.',
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Status Box
          ListTile(
            tileColor: Theme.of(context).colorScheme.surfaceContainerHighest
                .withAlpha(100),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            leading: Icon(
              hasKey ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
              color: hasKey ? Colors.green : Colors.orange,
              size: 28,
            ),
            title: Text(
              hasKey ? 'API Key Terpasang' : 'Belum Ada API Key',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: _isLoadingPreview
                ? const Text('Memeriksa...')
                : Text(
                    hasKey
                        ? 'Kunci aktif: $_currentKeyPreview'
                        : 'Masukkan API Key Anda di bawah',
                  ),
            trailing: hasKey
                ? IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    tooltip: 'Hapus Kunci',
                    onPressed: _handleDelete,
                  )
                : null,
          ),
          const SizedBox(height: 24),
          const Text(
            'Input API Key Baru',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _keyController,
            obscureText: _obscureText,
            decoration: InputDecoration(
              labelText: 'Gemini API Key',
              hintText: 'Contoh: AIzaSy...',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () {
                  setState(() {
                    _obscureText = !_obscureText;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: keyStatus.isLoading ? null : _handleSave,
            icon: keyStatus.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded),
            label: const Text('Simpan API Key'),
          ),
        ],
      ),
    );
  }
}
