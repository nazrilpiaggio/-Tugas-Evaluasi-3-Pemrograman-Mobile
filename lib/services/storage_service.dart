import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../config/app_constants.dart';

class StorageService {
  static final _s = Supabase.instance.client.storage;
  static const _uuid = Uuid();

  static Future<String> uploadStudioImage(XFile f) async {
    final path = '${_uuid.v4()}.jpg';
    await _s.from(AppConstants.bucketStudios).uploadBinary(path, await f.readAsBytes());
    return _s.from(AppConstants.bucketStudios).getPublicUrl(path);
  }

  /// Mengembalikan path file (disimpan di payments.proof_url).
  static Future<String> uploadProof(String bookingId, XFile f) async {
    final path = '$bookingId/${_uuid.v4()}.jpg';
    await _s.from(AppConstants.bucketProofs).uploadBinary(path, await f.readAsBytes());
    return path;
  }

  /// Foto disimpan di folder booking_id -> akses dikontrol policy storage.
  static Future<String> uploadPhoto(String bookingId, XFile f) async {
    final path = '$bookingId/${_uuid.v4()}.jpg';
    await _s.from(AppConstants.bucketPhotos).uploadBinary(path, await f.readAsBytes());
    return path;
  }

  static Future<String> signed(String bucket, String path, {int seconds = 3600}) =>
      _s.from(bucket).createSignedUrl(path, seconds);

  static Future<Map<String, String>> signedMany(String bucket, List<String> paths, {int seconds = 3600}) async {
    if (paths.isEmpty) return {};
    final res = await _s.from(bucket).createSignedUrls(paths, seconds);
    return {for (final r in res) r.path: r.signedUrl};
  }
}
