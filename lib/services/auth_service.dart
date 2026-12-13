import 'package:supabase_flutter/supabase_flutter.dart';
import 'local_database.dart';

class AuthService {
  static final _c = Supabase.instance.client;

  static Future<String?> register(String nama, String email, String pass) async {
    try {
      final r = await _c.auth.signUp(email: email, password: pass, data: {'nama': nama});
      if (r.session == null) return 'Akun dibuat. Silakan cek email untuk konfirmasi, lalu login.';
      return await _claimDevice();
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  /// Return null jika sukses, atau pesan error.
  static Future<String?> login(String email, String pass) async {
    try {
      await _c.auth.signInWithPassword(email: email, password: pass);
      return await _claimDevice();
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  /// Single device: customer hanya boleh aktif di satu perangkat.
  static Future<String?> _claimDevice() async {
    final uid = _c.auth.currentUser!.id;
    final me = await _c.from('users').select().eq('user_id', uid).single();
    if (me['role'] == 'admin') return null;
    final local = await LocalDatabase.deviceId();
    final active = me['device_id'] as String?;
    if (active != null && active != local) {
      await _c.auth.signOut();
      return 'Akun masih aktif di perangkat lain. Logout dari perangkat tersebut terlebih dahulu.';
    }
    await _c.from('users').update({'device_id': local}).eq('user_id', uid);
    return null;
  }

  static Future<void> logout() async {
    final u = _c.auth.currentUser;
    if (u != null) {
      try {
        await _c.from('users').update({'device_id': null}).eq('user_id', u.id);
      } catch (_) {}
    }
    await _c.auth.signOut();
  }
}
