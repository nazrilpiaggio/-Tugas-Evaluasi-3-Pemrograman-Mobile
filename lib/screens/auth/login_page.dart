import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../splash_screen.dart';

/// Halaman masuk & daftar dalam satu layar (tab Masuk / Daftar).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController(), _email = TextEditingController(), _pass = TextEditingController();
  bool _daftar = false, _loading = false;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _pesan(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final err = _daftar
        ? await AuthService.register(_nama.text.trim(), _email.text.trim(), _pass.text)
        : await AuthService.login(_email.text.trim(), _pass.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) return _pesan(err);
    goHome(context);
  }

  void _setMode(bool daftar) {
    if (_daftar == daftar) return;
    _form.currentState?.reset();
    setState(() => _daftar = daftar);
  }

  Widget _sparkle(double size, {Color color = AppTheme.red, double opacity = .5}) =>
      Text('+', style: TextStyle(fontSize: size, color: color.withOpacity(opacity), fontWeight: FontWeight.w300, height: 1));

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ResponsiveHelper.center(
            Stack(children: [
              Positioned(top: 28, right: 34, child: _sparkle(22)),
              Positioned(top: 100, left: 34, child: Icon(Icons.star_rounded, size: 12, color: AppTheme.red.withOpacity(.35))),
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
                child: Form(
                  key: _form,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppTheme.pink,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppTheme.pinkBorder),
                        ),
                        child: const Icon(Icons.photo_camera_outlined, size: 34, color: AppTheme.red),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(_daftar ? 'Buat akun baru' : 'Selamat datang kembali!',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(
                        _daftar ? 'Yuk, daftar dan mulai booking studio favoritmu.' : 'Yuk, masuk untuk lanjut ke studio favoritmu.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTheme.muted, fontSize: 14)),
                    const SizedBox(height: 24),
                    _tabs(),
                    const SizedBox(height: 22),
                    if (_daftar) CustomTextField(controller: _nama, label: 'Nama Lengkap'),
                    CustomTextField(controller: _email, label: 'Email', keyboard: TextInputType.emailAddress),
                    CustomTextField(
                      controller: _pass,
                      label: 'Kata Sandi',
                      obscure: true,
                      validator: _daftar ? (v) => (v == null || v.length < 6) ? 'Minimal 6 karakter' : null : null,
                    ),
                    if (!_daftar)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _pesan('Fitur lupa kata sandi belum tersedia.'),
                          style: TextButton.styleFrom(foregroundColor: AppTheme.red, padding: const EdgeInsets.symmetric(horizontal: 2)),
                          child: const Text('Lupa kata sandi?', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      )
                    else
                      const SizedBox(height: 8),
                    const SizedBox(height: 4),
                    CustomButton(label: _daftar ? 'Daftar' : 'Masuk', loading: _loading, onPressed: _submit),
                    const SizedBox(height: 22),
                    Row(children: const [
                      Expanded(child: Divider(color: AppTheme.border)),
                      Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: Text('atau', style: TextStyle(color: AppTheme.muted, fontSize: 12))),
                      Expanded(child: Divider(color: AppTheme.border)),
                    ]),
                    const SizedBox(height: 22),
                    _googleButton(),
                  ]),
                ),
              ),
            ]),
            maxWidth: ResponsiveHelper.formMaxWidth,
          ),
        ),
      );

  Widget _tabs() => Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Expanded(child: _tab('Masuk', !_daftar, () => _setMode(false))),
          Expanded(child: _tab('Daftar', _daftar, () => _setMode(true))),
        ]),
      );

  Widget _tab(String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: active ? AppTheme.gradient : null,
            borderRadius: BorderRadius.circular(16),
            boxShadow: active ? [BoxShadow(color: AppTheme.red.withOpacity(.25), blurRadius: 12, offset: const Offset(0, 4))] : null,
          ),
          child: Text(label,
              style: TextStyle(fontWeight: FontWeight.w800, color: active ? Colors.white : AppTheme.muted)),
        ),
      );

  Widget _googleButton() => SizedBox(
        height: 54,
        child: OutlinedButton(
          onPressed: () => _pesan('Masuk dengan Google belum diaktifkan.'),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.ink,
            side: const BorderSide(color: AppTheme.border),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            ShaderMask(
              shaderCallback: (r) => const SweepGradient(
                colors: [Color(0xFF4285F4), Color(0xFF34A853), Color(0xFFFBBC05), Color(0xFFEA4335), Color(0xFF4285F4)],
              ).createShader(r),
              child: const Text('G', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
            const SizedBox(width: 12),
            const Text('Masuk dengan Google', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ]),
        ),
      );
}
