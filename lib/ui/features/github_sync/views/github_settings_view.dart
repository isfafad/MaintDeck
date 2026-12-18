import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/saving_overlay.dart';
import '../../logbook/view_models/logbook_view_model.dart';

/// Focused PAT configuration & append-push screen for `Maganghub-logbook.txt`.
class GithubSettingsView extends StatefulWidget {
  const GithubSettingsView({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<GithubSettingsView> createState() => _GithubSettingsViewState();
}

class _GithubSettingsViewState extends State<GithubSettingsView> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _ownerCtrl;
  late final TextEditingController _repoCtrl;
  late final TextEditingController _branchCtrl;
  late final TextEditingController _txtPathCtrl;
  late final TextEditingController _mdPathCtrl;
  late final TextEditingController _tokenCtrl;
  late final TextEditingController _commitMsgCtrl;

  late bool _alsoGenerateMarkdown;
  late bool _autoPush;
  bool _obscureToken = true;
  bool _loadedSecrets = false;

  @override
  void initState() {
    super.initState();
    final s = widget.viewModel.githubSettings;
    _ownerCtrl = TextEditingController(text: s.owner);
    _repoCtrl = TextEditingController(text: s.repo);
    _branchCtrl = TextEditingController(
      text: s.branch.isEmpty ? 'main' : s.branch,
    );
    _txtPathCtrl = TextEditingController(
      text: s.txtFilePath.isEmpty ? 'Maganghub-logbook.txt' : s.txtFilePath,
    );
    _mdPathCtrl = TextEditingController(
      text: s.mdFilePath.isEmpty ? 'Maganghub-logbook.md' : s.mdFilePath,
    );
    _tokenCtrl = TextEditingController();
    _commitMsgCtrl = TextEditingController();
    _alsoGenerateMarkdown = s.alsoGenerateMarkdown;
    _autoPush = s.autoPush;
    _loadSecrets();
  }

  Future<void> _loadSecrets() async {
    final token = await widget.viewModel.readGithubToken();
    if (!mounted) return;
    setState(() {
      _tokenCtrl.text = token ?? '';
      _loadedSecrets = true;
    });
  }

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _repoCtrl.dispose();
    _branchCtrl.dispose();
    _txtPathCtrl.dispose();
    _mdPathCtrl.dispose();
    _tokenCtrl.dispose();
    _commitMsgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final settings = widget.viewModel.githubSettings;
        final isSyncing = widget.viewModel.isSyncing;
        final pendingTxt = widget.viewModel.previewPendingTxt();
        final dateFmt = DateFormat('dd MMM yyyy, HH:mm');

        return SavingOverlay(
          isSaving: isSyncing,
          message: 'Menyinkronkan dengan GitHub...',
          child: Scaffold(
            appBar: AppBar(title: const Text('GitHub Sync (PAT)')),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.viewModel.errorMessage != null)
                  _FeedbackBanner(
                    message: widget.viewModel.errorMessage!,
                    isError: true,
                  ),
                if (widget.viewModel.statusMessage != null)
                  _FeedbackBanner(
                    message: widget.viewModel.statusMessage!,
                    isError: false,
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Repository Target',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Gunakan GitHub Personal Access Token (PAT) dengan izin Contents (Read & Write). Aplikasi akan membaca isi file lama di GitHub lalu menambahkan (append) entri logbook baru di bawahnya.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _tokenCtrl,
                          obscureText: _obscureToken,
                          enabled: _loadedSecrets,
                          decoration: InputDecoration(
                            labelText: 'GitHub Personal Access Token (PAT) *',
                            hintText: 'github_pat_... atau ghp_...',
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureToken
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscureToken = !_obscureToken,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _ownerCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Owner / Username *',
                                  hintText: 'username-github',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _repoCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Repo *',
                                  hintText: 'nama-repo-magang',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _branchCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Branch',
                                  hintText: 'main',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _txtPathCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'File Logbook (.txt)',
                                  hintText: 'Maganghub-logbook.txt',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _alsoGenerateMarkdown,
                          onChanged: (v) =>
                              setState(() => _alsoGenerateMarkdown = v),
                          title: const Text('Sertakan file Markdown (.md)'),
                          subtitle: const Text(
                            'Ikut menambahkan entri ke file .md agar rapi dibaca di GitHub.',
                          ),
                        ),
                        if (_alsoGenerateMarkdown) ...[
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _mdPathCtrl,
                            decoration: const InputDecoration(
                              labelText: 'File Markdown (.md)',
                              hintText: 'Maganghub-logbook.md',
                            ),
                          ),
                        ],
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _autoPush,
                          onChanged: (v) => setState(() => _autoPush = v),
                          title: const Text('Auto-push saat simpan logbook'),
                          subtitle: const Text(
                            'Langsung append & push ke GitHub setiap menyimpan catatan harian.',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSyncing ? null : _saveOnly,
                                child: const Text('Simpan'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: isSyncing ? null : _saveAndTest,
                                icon: const Icon(Icons.verified_user_outlined),
                                label: const Text('Tes Koneksi'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Append & Push ke GitHub',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Entri logbook harian baru siap push: ${widget.viewModel.pendingSyncCount} item'
                          '${settings.lastSyncedAt != null ? '\nSync terakhir: ${dateFmt.format(settings.lastSyncedAt!)}' : ''}',
                        ),
                        if (pendingTxt.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Preview baris yang akan ditambahkan:',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: SelectableText(
                              pendingTxt.trim(),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _commitMsgCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Commit Message (Opsional)',
                            hintText: 'Kosongkan untuk pesan commit otomatis',
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: isSyncing ? null : _pushNow,
                            icon: isSyncing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.cloud_upload),
                            label: Text(
                              isSyncing
                                  ? 'Sedang Append & Push...'
                                  : 'Push ke GitHub Sekarang',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: isSyncing ? null : _pullFromTxt,
                            icon: const Icon(Icons.cloud_download_outlined),
                            label: const Text('Tarik Semua Tanggal dari .txt'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: isSyncing ? null : _syncMdFromTxt,
                                icon: const Icon(Icons.sync_alt_rounded),
                                label: const Text('Sync .md dari .txt'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: isSyncing
                                    ? null
                                    : () => _openRemotePreview(context),
                                icon: const Icon(Icons.visibility_outlined),
                                label: const Text('Lihat Semua Isi'),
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

  Future<void> _saveOnly() async {
    final current = widget.viewModel.githubSettings;
    final updated = current.copyWith(
      owner: _ownerCtrl.text.trim(),
      repo: _repoCtrl.text.trim(),
      branch: _branchCtrl.text.trim().isEmpty
          ? 'main'
          : _branchCtrl.text.trim(),
      txtFilePath: _txtPathCtrl.text.trim().isEmpty
          ? 'Maganghub-logbook.txt'
          : _txtPathCtrl.text.trim(),
      alsoGenerateMarkdown: _alsoGenerateMarkdown,
      mdFilePath: _mdPathCtrl.text.trim().isEmpty
          ? 'Maganghub-logbook.md'
          : _mdPathCtrl.text.trim(),
      autoPush: _autoPush,
    );
    await widget.viewModel.saveGithubConfig(
      settings: updated,
      token: _tokenCtrl.text,
    );
  }

  Future<void> _saveAndTest() async {
    await _saveOnly();
    await widget.viewModel.testGithubConnection();
  }

  Future<void> _pushNow() async {
    await _saveOnly();
    await widget.viewModel.pushToGithub(commitMessage: _commitMsgCtrl.text);
  }

  Future<void> _pullFromTxt() async {
    await _saveOnly();
    await widget.viewModel.pullDailyLogsFromRemoteTxt();
  }

  Future<void> _syncMdFromTxt() async {
    await _saveOnly();
    final res = await widget.viewModel.syncMarkdownFromRemoteTxt();
    if (res != null && mounted) {
      setState(() => _alsoGenerateMarkdown = true);
    }
  }

  Future<void> _openRemotePreview(BuildContext context) async {
    await _saveOnly();
    final res = await widget.viewModel.fetchRemoteLogbookPreview();
    if (res == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => DefaultTabController(
        length: 2,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SizedBox(
            width: 520,
            height: 540,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Isi Logbook di GitHub',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const TabBar(
                  tabs: [
                    Tab(text: 'Markdown (.md)'),
                    Tab(text: 'Teks Asli (.txt)'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(14),
                        child: SelectableText(
                          res.mdContent,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ),
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(14),
                        child: SelectableText(
                          res.txtContent,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final bg = isError ? const Color(0xFFFCE8E6) : const Color(0xFFE6F4EA);
    final fg = isError ? const Color(0xFFC5221F) : const Color(0xFF137333);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: fg, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
