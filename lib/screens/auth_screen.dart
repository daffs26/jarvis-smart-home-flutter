import 'package:flutter/material.dart';

import '../state/home_profile_state.dart';
import '../state/theme_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Halaman akses awal (Masuk & Buat Akun) bergaya minimalis bersih
/// dengan palet warna Slate dan Blue milik J.A.R.V.I.S.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.homeProfileState,
    required this.themeState,
  });

  final HomeProfileState homeProfileState;
  final ThemeState themeState;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _agreedToTerms = false;
  String? _errorMessage;
  String? _infoMessage;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(bool registerMode) {
    if (_isRegisterMode == registerMode) return;
    setState(() {
      _isRegisterMode = registerMode;
      _errorMessage = null;
      _infoMessage = null;
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() => _infoMessage = null);

    if (_isRegisterMode && !_agreedToTerms) {
      setState(() {
        _errorMessage = 'Setujui Syarat & Ketentuan terlebih dahulu.';
      });
      return;
    }

    final String? error;
    if (_isRegisterMode) {
      error = widget.homeProfileState.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      error = widget.homeProfileState.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    setState(() => _errorMessage = error);
  }

  void _handleSocialLogin(String provider) {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _infoMessage =
          'Login dengan $provider disimulasikan secara lokal. Gunakan form di atas atau tombol Masuk Mode Demo untuk mencoba aplikasi.';
    });
  }

  void _handleForgotPassword() {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _infoMessage =
          'Aplikasi berjalan dalam mode simulasi lokal tanpa pengiriman email. Anda dapat masuk dengan password minimal 6 karakter atau gunakan Mode Demo.';
    });
  }

  void _showTermsSheet() {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Syarat & Ketentuan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '1. J.A.R.V.I.S merupakan aplikasi simulasi smart home yang berjalan lokal di perangkat Anda.\n'
                  '2. Data akun, profil rumah, perangkat, dan jadwal hanya disimpan sementara di memori selama sesi berlangsung.\n'
                  '3. Aplikasi tidak terhubung ke hardware IoT fisik maupun server eksternal.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  onPressed: () {
                    setState(() {
                      _agreedToTerms = true;
                      if (_errorMessage ==
                          'Setujui Syarat & Ketentuan terlebih dahulu.') {
                        _errorMessage = null;
                      }
                    });
                    Navigator.of(context).pop();
                  },
                  child: const Text('Saya Mengerti & Setuju'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final bgColor = isDark ? AppColors.bgDark : AppColors.surfaceLight;
    final fieldFill = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Text(
                          'J.A.R.V.I.S',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.8,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegisterMode ? 'Buat Akun' : 'Masuk',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegisterMode
                            ? 'Isi data Anda di bawah atau daftar dengan akun sosial.'
                            : 'Halo, selamat datang kembali di rumah pintar Anda.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_isRegisterMode) ...[
                        _LabeledField(
                          label: 'Nama Lengkap',
                          child: TextField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              context,
                              hintText: 'Budi Santoso',
                              fillColor: fieldFill,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _LabeledField(
                        label: 'Email',
                        child: TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration(
                            context,
                            hintText: 'contoh@gmail.com',
                            fillColor: fieldFill,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _LabeledField(
                        label: 'Password',
                        child: TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          onSubmitted: (_) => _submit(),
                          decoration: _inputDecoration(
                            context,
                            hintText: _isRegisterMode
                                ? 'Minimal 6 karakter'
                                : '••••••••••••',
                            fillColor: fieldFill,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Tampilkan password'
                                  : 'Sembunyikan password',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: scheme.onSurfaceVariant,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_isRegisterMode)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _agreedToTerms,
                                onChanged: (val) => setState(
                                  () => _agreedToTerms = val ?? false,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                side: BorderSide(color: scheme.outline),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Setuju dengan ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _showTermsSheet,
                                    child: Text(
                                      'Syarat & Ketentuan',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.primary,
                                        decoration: TextDecoration.underline,
                                        decorationColor: scheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      else
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: _handleForgotPassword,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              child: Text(
                                'Lupa Password?',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.primary,
                                  decoration: TextDecoration.underline,
                                  decorationColor: scheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        StatusBanner(
                          icon: Icons.error_outline,
                          title: 'Data belum valid',
                          message: _errorMessage!,
                          color: AppColors.danger,
                        ),
                      ],
                      if (_infoMessage != null) ...[
                        const SizedBox(height: 16),
                        StatusBanner(
                          icon: Icons.info_outline,
                          title: 'Mode simulasi lokal',
                          message: _infoMessage!,
                          color: scheme.primary,
                        ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: Text(_isRegisterMode ? 'Daftar' : 'Masuk'),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(child: Divider(color: scheme.outline)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              _isRegisterMode
                                  ? 'Atau daftar dengan'
                                  : 'Atau masuk dengan',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: scheme.outline)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _SocialCircleButton(
                            tooltip: 'Lanjutkan dengan Apple',
                            borderColor: scheme.outline,
                            fillColor: fieldFill,
                            onTap: () => _handleSocialLogin('Apple'),
                            child: Icon(
                              Icons.apple,
                              size: 24,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 16),
                          _SocialCircleButton(
                            tooltip: 'Lanjutkan dengan Google',
                            borderColor: scheme.outline,
                            fillColor: fieldFill,
                            onTap: () => _handleSocialLogin('Google'),
                            child: const _GoogleMark(size: 20),
                          ),
                          const SizedBox(width: 16),
                          _SocialCircleButton(
                            tooltip: 'Lanjutkan dengan Facebook',
                            borderColor: scheme.outline,
                            fillColor: fieldFill,
                            onTap: () => _handleSocialLogin('Facebook'),
                            child: Icon(
                              Icons.facebook,
                              size: 24,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isRegisterMode
                                ? 'Sudah punya akun? '
                                : 'Belum punya akun? ',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurface,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _switchMode(!_isRegisterMode),
                            child: Text(
                              _isRegisterMode ? 'Masuk' : 'Daftar',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: scheme.primary,
                                decoration: TextDecoration.underline,
                                decorationColor: scheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: widget.homeProfileState.enterDemoMode,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            shape: const StadiumBorder(),
                            side: BorderSide(color: scheme.outline),
                          ),
                          icon: const Icon(Icons.play_arrow_outlined, size: 18),
                          label: const Text('Masuk Mode Demo'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: ListenableBuilder(
                listenable: widget.themeState,
                builder: (context, _) {
                  return IconButton(
                    tooltip: widget.themeState.isDarkMode
                        ? 'Aktifkan Mode Terang'
                        : 'Aktifkan Mode Gelap',
                    onPressed: widget.themeState.toggleTheme,
                    icon: Icon(
                      widget.themeState.isDarkMode
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String hintText,
    required Color fillColor,
    Widget? suffixIcon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        fontSize: 14,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.72),
      ),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _SocialCircleButton extends StatelessWidget {
  const _SocialCircleButton({
    required this.tooltip,
    required this.borderColor,
    required this.fillColor,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final Color borderColor;
  final Color fillColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: fillColor,
        shape: CircleBorder(side: BorderSide(color: borderColor)),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 50,
            height: 50,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

/// Ikon Google "G" sederhana tanpa aset gambar atau package eksternal.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleMarkPainter(),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.2;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Merah (atas)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.35, 1.58, false, paint);

    // Kuning (kiri)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.60, false, paint);

    // Hijau (bawah)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.76, 1.61, false, paint);

    // Biru (kanan)
    paint.color = AppColors.primaryLight;
    canvas.drawArc(rect, -0.08, 0.86, false, paint);

    // Garis horizontal tengah biru
    final centerY = size.height / 2;
    final barPaint = Paint()
      ..color = AppColors.primaryLight
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTRB(
        size.width * 0.5,
        centerY - strokeWidth / 2,
        size.width - strokeWidth * 0.02,
        centerY + strokeWidth / 2,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
