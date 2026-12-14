import 'package:flutter/material.dart';

import '../../styles/index.dart';
import 'update_service.dart';

class UpdateDialog extends StatefulWidget {
  final UpdateInfo info;
  final String currentVersion;

  const UpdateDialog({
    super.key,
    required this.info,
    required this.currentVersion,
  });

  static Future<void> show(
    BuildContext context, {
    required UpdateInfo info,
    required String currentVersion,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(info: info, currentVersion: currentVersion),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _downloading = false;
  double _progress = 0;
  String? _error;

  Future<void> _startDownload() async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
    });

    final err = await UpdateService.downloadAndInstall(
      widget.info,
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _downloading = false;
        _error = err;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).toStringAsFixed(0);
    return AlertDialog(
      title: Text('Có bản cập nhật mới v${widget.info.version}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phiên bản hiện tại: v${widget.currentVersion}',
            style: CommonStyle.subtleCaption,
          ),
          const SizedBox(height: CommonStyle.gapSm),
          if (widget.info.notes.isNotEmpty) Text(widget.info.notes),
          if (_downloading) ...[
            const SizedBox(height: CommonStyle.gapMd),
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 6),
            Text('Đang tải gói cài đặt... $pct%'),
          ],
          if (_error != null) ...[
            const SizedBox(height: CommonStyle.gapSm),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.expense, fontSize: 13),
            ),
          ],
        ],
      ),
      actions: [
        if (!_downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Để sau'),
          ),
        FilledButton.icon(
          onPressed: _downloading ? null : _startDownload,
          icon: const Icon(Icons.system_update),
          label: Text(_downloading ? 'Đang tải...' : 'Cập nhật ngay'),
        ),
      ],
    );
  }
}
