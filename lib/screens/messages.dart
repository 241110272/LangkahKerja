import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/exports.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';

class RecruitmentChatPage extends StatefulWidget {
  const RecruitmentChatPage({
    super.key,
    required this.store,
    required this.applicantId,
    required this.title,
    this.subtitle = '',
  });
  final JobStore store;
  final String applicantId;
  final String title;
  final String subtitle;

  @override
  State<RecruitmentChatPage> createState() => _RecruitmentChatPageState();
}

class _RecruitmentChatPageState extends State<RecruitmentChatPage> {
  final message = TextEditingController();
  final scroll = ScrollController();
  bool busy = false;
  bool cvBusy = false;

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) features.markThreadRead(widget.applicantId);
    });
  }

  @override
  void dispose() {
    message.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await features.sendMessage(widget.applicantId, text: message.text);
      message.clear();
      if (mounted) setState(() => busy = false);
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, 'Pesan belum dapat dikirim. Coba lagi.');
    }
  }

  Future<void> _sendCv() async {
    if (cvBusy) return;
    setState(() => cvBusy = true);
    try {
      await features.sendCvAttachment(
        widget.applicantId,
        text: message.text.trim(),
      );
      message.clear();
      if (mounted) {
        setState(() => cvBusy = false);
        showSnack(context, 'CV PDF terkirim.');
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => cvBusy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => cvBusy = false);
      showSnack(context, 'CV belum dapat dikirim. Coba lagi.');
    }
  }

  Future<void> _pickTemplate() async {
    final isSeeker = store.features.isSeeker;
    final templates = isSeeker
        ? const [
            'Halo, terima kasih atas kesempatan wawancaranya. Saya menantikan informasi tahap berikutnya.',
            'Halo, saya ingin memastikan ketersediaan jadwal untuk tahap seleksi berikutnya. Saya tersedia pada hari kerja.',
            'Terima kasih, saya telah menerima informasi terbaru dan akan menyiapkan dokumen yang diminta.',
          ]
        : const [
            'Halo, terima kasih atas lamaran Anda. Kami ingin mengundang Anda untuk tahap wawancara berikutnya.',
            'Halo, mohon kirimkan dokumen pendukung (portofolio/sertifikat) melalui balasan ini.',
            'Halo, terima kasih atas waktu Anda. Saat ini proses seleksi masih berjalan dan kami akan mengabari perkembangannya.',
          ];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih template pesan',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Kamu masih bisa mengedit sebelum mengirim.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 8),
              for (final t in templates)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 20,
                  ),
                  title: Text(
                    t,
                    style: const TextStyle(fontSize: 13, height: 1.45),
                  ),
                  onTap: () => Navigator.pop(ctx, t),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      message.text = chosen;
      message.selection = TextSelection.collapsed(offset: chosen.length);
    }
  }

  Future<void> _shareAttachment(Map<String, dynamic> attachment) async {
    try {
      final bytes = base64Decode('${attachment['dataBase64'] ?? ''}');
      await sharePdfDocument(
        context,
        bytes,
        '${attachment['name'] ?? 'dokumen.pdf'}',
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Lampiran belum dapat dibagikan.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final messages =
          features.messagesForApplicant(widget.applicantId)
              as List<Map<String, dynamic>>;
      final userId = store.currentUser?.id;
      if (userId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && features.unreadMessages(widget.applicantId) > 0) {
            features.markThreadRead(widget.applicantId);
          }
        });
      }
      return Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pesan Rekrutmen', style: TextStyle(fontSize: 17)),
              if (widget.subtitle.isNotEmpty)
                Text(
                  '${widget.title} · ${widget.subtitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              children: [
                Expanded(
                  child: messages.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: EmptyState(
                            icon: Icons.forum_outlined,
                            title: 'Belum ada pesan',
                            message:
                                'Mulai percakapan tentang lamaran ini. Pesan hanya dapat dibaca olehmu dan pihak terkait lamaran.',
                          ),
                        )
                      : ListView.builder(
                          controller: scroll,
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final m = messages[index];
                            if (m['senderRole'] == 'system') {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: lavender.withValues(alpha: .6),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${m['text'] ?? ''}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: plum,
                                        fontWeight: FontWeight.w600,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }
                            final mine = m['senderId'] == userId;
                            final attachment = m['attachment'] is Map
                                ? Map<String, dynamic>.from(
                                    m['attachment'] as Map,
                                  )
                                : null;
                            return Align(
                              alignment: mine
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.sizeOf(context).width * .78,
                                ),
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: mine ? plum : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: mine ? null : Border.all(color: line),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if ('${m['text'] ?? ''}'.trim().isNotEmpty)
                                      Text(
                                        '${m['text']}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.45,
                                          color: mine ? Colors.white : ink,
                                        ),
                                      ),
                                    if (attachment != null) ...[
                                      if ('${m['text'] ?? ''}'
                                          .trim()
                                          .isNotEmpty)
                                        const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () =>
                                            _shareAttachment(attachment),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: mine
                                                ? Colors.white.withValues(
                                                    alpha: .14,
                                                  )
                                                : canvas,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.picture_as_pdf_outlined,
                                                size: 18,
                                                color: mine
                                                    ? Colors.white
                                                    : plum,
                                              ),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  '${attachment['name'] ?? 'Lampiran.pdf'} · bagikan/simpan',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: mine
                                                        ? Colors.white
                                                        : plum,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 4),
                                    Text(
                                      '${formatIdDateFromString('${m['at'] ?? ''}')}${mine ? (m['readAt'] == null ? ' · Terkirim' : ' · Dibaca') : ''}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: mine ? Colors.white70 : muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: line)),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    12,
                    8,
                    12,
                    MediaQuery.viewInsetsOf(context).bottom + 8,
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            TextButton.icon(
                              onPressed: _pickTemplate,
                              icon: const Icon(
                                Icons.article_outlined,
                                size: 17,
                              ),
                              label: const Text('Template'),
                            ),
                            if (features.isSeeker)
                              TextButton.icon(
                                onPressed: cvBusy ? null : _sendCv,
                                icon: const Icon(
                                  Icons.attach_file_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  cvBusy ? 'Menyiapkan CV...' : 'Kirim CV PDF',
                                ),
                              ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                key: const ValueKey('chat-input'),
                                controller: message,
                                minLines: 1,
                                maxLines: 4,
                                maxLength: 2000,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  hintText: 'Tulis pesan...',
                                  counterText: '',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 52,
                              height: 52,
                              child: IconButton.filled(
                                key: const ValueKey('chat-send'),
                                tooltip: 'Kirim pesan',
                                onPressed: busy ? null : _send,
                                icon: const Icon(Icons.send_rounded, size: 20),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
