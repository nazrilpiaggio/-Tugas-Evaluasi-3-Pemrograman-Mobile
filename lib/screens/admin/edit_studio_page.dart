import 'package:flutter/material.dart';
import '../../models/studio_model.dart';
import 'tambah_studio_page.dart';

class EditStudioPage extends StatelessWidget {
  final StudioModel studio;
  const EditStudioPage({super.key, required this.studio});
  @override
  Widget build(BuildContext context) => TambahStudioPage(studio: studio);
}
