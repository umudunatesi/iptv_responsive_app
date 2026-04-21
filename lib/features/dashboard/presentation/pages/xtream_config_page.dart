import 'package:flutter/material.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/xtream/xtream_config.dart';

class XtreamConfigPage extends StatefulWidget {
  const XtreamConfigPage({super.key});

  @override
  State<XtreamConfigPage> createState() => _XtreamConfigPageState();
}

class _XtreamConfigPageState extends State<XtreamConfigPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _serverController;

  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _serverFocus = FocusNode();

  bool _obscurePassword = true;

  String _activeFieldLabel = '';
  String _activeFieldValue = '';

  @override
  void initState() {
    super.initState();

    final current = AppSession.config;

    _usernameController = TextEditingController(text: current?.username ?? '');
    _passwordController = TextEditingController(text: current?.password ?? '');
    _serverController = TextEditingController(text: current?.baseUrl ?? '');

    _usernameFocus.addListener(_handleFocusChange);
    _passwordFocus.addListener(_handleFocusChange);
    _serverFocus.addListener(_handleFocusChange);

    _usernameController.addListener(_handleTextChange);
    _passwordController.addListener(_handleTextChange);
    _serverController.addListener(_handleTextChange);
  }

  @override
  void dispose() {
    _usernameFocus.removeListener(_handleFocusChange);
    _passwordFocus.removeListener(_handleFocusChange);
    _serverFocus.removeListener(_handleFocusChange);

    _usernameController.removeListener(_handleTextChange);
    _passwordController.removeListener(_handleTextChange);
    _serverController.removeListener(_handleTextChange);

    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _serverFocus.dispose();

    _usernameController.dispose();
    _passwordController.dispose();
    _serverController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {
      if (_usernameFocus.hasFocus) {
        _activeFieldLabel = 'Kullanıcı Adı';
        _activeFieldValue = _usernameController.text;
      } else if (_passwordFocus.hasFocus) {
        _activeFieldLabel = 'Şifre';
        _activeFieldValue = _passwordController.text;
      } else if (_serverFocus.hasFocus) {
        _activeFieldLabel = 'Server / Url';
        _activeFieldValue = _serverController.text;
      } else {
        _activeFieldLabel = '';
        _activeFieldValue = '';
      }
    });
  }

  void _handleTextChange() {
    if (!mounted) return;

    setState(() {
      if (_usernameFocus.hasFocus) {
        _activeFieldLabel = 'Kullanıcı Adı';
        _activeFieldValue = _usernameController.text;
      } else if (_passwordFocus.hasFocus) {
        _activeFieldLabel = 'Şifre';
        _activeFieldValue = _passwordController.text;
      } else if (_serverFocus.hasFocus) {
        _activeFieldLabel = 'Server / Url';
        _activeFieldValue = _serverController.text;
      }
    });
  }

  Widget _buildDefaultContextMenu(
    BuildContext context,
    EditableTextState editableTextState,
  ) {
    return AdaptiveTextSelectionToolbar.editableText(
      editableTextState: editableTextState,
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final config = XtreamConfig(
      baseUrl: _serverController.text.trim(),
      username: _usernameController.text.trim(),
      password: _passwordController.text.trim(),
    );

    await AppSession.setConfig(config);

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _clear() async {
    _usernameController.clear();
    _passwordController.clear();
    _serverController.clear();

    await AppSession.clear();

    if (!mounted) return;
    setState(() {
      _activeFieldLabel = '';
      _activeFieldValue = '';
    });
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: Colors.white70,
        fontSize: 12,
      ),
      prefixIcon: Icon(
        icon,
        color: Colors.white70,
        size: 17,
      ),
      suffixIcon: suffixIcon,
      isDense: true,
      filled: true,
      fillColor: const Color(0xFF10182A),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF4057E2),
          width: 1.1,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Colors.redAccent,
          width: 1,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Colors.redAccent,
          width: 1.1,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 12,
      ),
      errorStyle: const TextStyle(
        fontSize: 9,
        height: 1,
      ),
    );
  }

  bool get _isPreviewVisible => _activeFieldLabel.isNotEmpty;

  String get _previewValue {
    if (_activeFieldLabel == 'Şifre' && _obscurePassword) {
      return _activeFieldValue.isEmpty ? '' : '•' * _activeFieldValue.length;
    }
    return _activeFieldValue;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    final previewVisible = _isPreviewVisible && bottomInset > 0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFF020B2A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF020B2A),
        elevation: 0,
        toolbarHeight: 28,
        leadingWidth: 34,
        titleSpacing: 0,
        centerTitle: true,
        leading: IconButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back, size: 18),
        ),
        title: const Text(
          'Xtream Giriş',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  4,
                  12,
                  previewVisible ? 70 : 8,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 430,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1323),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.06),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Xtream Giriş',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Bilgileri girip kaydet butonuna basın.',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _usernameController,
                              focusNode: _usernameFocus,
                              textInputAction: TextInputAction.next,
                              enableInteractiveSelection: true,
                              contextMenuBuilder: (context, editableTextState) {
                                return _buildDefaultContextMenu(
                                  context,
                                  editableTextState,
                                );
                              },
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(
                                label: 'Kullanıcı Adı',
                                icon: Icons.person_outline,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Zorunlu alan';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.next,
                              enableInteractiveSelection: true,
                              contextMenuBuilder: (context, editableTextState) {
                                return _buildDefaultContextMenu(
                                  context,
                                  editableTextState,
                                );
                              },
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(
                                label: 'Şifre',
                                icon: Icons.lock_outline,
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.white70,
                                    size: 18,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Zorunlu alan';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _serverController,
                              focusNode: _serverFocus,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _save(),
                              enableInteractiveSelection: true,
                              contextMenuBuilder: (context, editableTextState) {
                                return _buildDefaultContextMenu(
                                  context,
                                  editableTextState,
                                );
                              },
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(
                                label: 'Server / Url',
                                icon: Icons.language,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Zorunlu alan';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 38,
                                    child: ElevatedButton.icon(
                                      onPressed: _save,
                                      icon: const Icon(
                                        Icons.save_outlined,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Kaydet',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF4057E2),
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.zero,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 38,
                                    child: OutlinedButton.icon(
                                      onPressed: _clear,
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Temizle',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.zero,
                                        side: const BorderSide(
                                          color: Colors.white24,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (previewVisible)
              Positioned(
                left: 12,
                right: 12,
                bottom: bottomInset + 8,
                child: _KeyboardPreviewBox(
                  label: _activeFieldLabel,
                  value: _previewValue,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _KeyboardPreviewBox extends StatelessWidget {
  final String label;
  final String value;

  const _KeyboardPreviewBox({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1A31),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF4057E2).withOpacity(0.55),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.28),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(
              Icons.edit_outlined,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '$label: ',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: value.isEmpty ? 'Yazmaya başlayın...' : value,
                      style: TextStyle(
                        color: value.isEmpty ? Colors.white38 : Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}