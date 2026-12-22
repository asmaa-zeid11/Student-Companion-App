import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../models/material_model.dart';
import '../services/materials_service.dart' show isMaterialUrl;
import '../providers/materials_provider.dart';

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  String _selectedCourse = 'Programming';

  final List<String> _courseOptions = [
    'Programming',
    'Database',
    'Mathematics',
    'Data Structures',
    'Computer Networks',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MaterialsProvider>().loadMaterials();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (result.isEmpty) return;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('Please sign in again.');
      if ((result.single.lengthSync() ?? 0) > 25 * 1024 * 1024) {
        throw const FormatException('Choose a file up to 25 MB.');
      }

      final pickedFile = result.single;
      final file = pickedFile;
      final extension = pickedFile.extension?.toLowerCase() ?? '';

      if (!mounted) return;

      _titleController.text = pickedFile.name;

      final shouldUpload = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Upload Material'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Material Title',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCourse,
                  decoration: const InputDecoration(labelText: 'Select Course'),
                  items: _courseOptions.map((course) {
                    return DropdownMenuItem(value: course, child: Text(course));
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCourse = value);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (_titleController.text.trim().isNotEmpty) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: const Text('Upload'),
              ),
            ],
          );
        },
      );

      if (shouldUpload != true || !mounted) return;

      await context.read<MaterialsProvider>().uploadMaterial(
        file: file,
        title: _titleController.text.trim(),
        courseName: _selectedCourse,
        fileType: extension,
        uploadedBy: uid,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Material uploaded successfully')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Upload failed: $error')));
    }
  }

  Future<void> _downloadAndOpen(MaterialModel material) async {
    try {
      if (kIsWeb) {
        final uri = Uri.parse(material.fileUrl);
        if (!isMaterialUrl(uri) ||
            !await launchUrl(uri, webOnlyWindowName: '_blank')) {
          throw const FormatException('Cannot open this material.');
        }
        return;
      }
      final file = await context.read<MaterialsProvider>().downloadMaterial(
        material,
      );

      if (!mounted) return;

      final result = await OpenFilex.open(file.path);

      if (!mounted) return;

      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('File saved at: ${file.path}')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File downloaded and opened')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Download failed: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      appBar: AppBar(
        title: const Text(
          'Study Materials',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202B45),
        elevation: 0,
      ),
      body: Consumer<MaterialsProvider>(
        builder: (context, provider, child) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  onChanged: provider.searchMaterials,
                  decoration: InputDecoration(
                    hintText: 'Search materials...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 45,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _courseChip('All', provider),
                    ..._courseOptions.map(
                      (course) => _courseChip(course, provider),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: provider.isLoading ? null : _pickAndUpload,
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Upload Material'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              if (provider.isDownloading) const LinearProgressIndicator(),
              Expanded(
                child: provider.isLoading && provider.materials.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : provider.errorMessage != null &&
                          provider.materials.isEmpty
                    ? Center(child: Text(provider.errorMessage!))
                    : provider.materials.isEmpty
                    ? const Center(child: Text('No materials found'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.materials.length,
                        itemBuilder: (context, index) {
                          final material = provider.materials[index];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFF56CCF2),
                                child: Icon(
                                  material.fileType == 'pdf'
                                      ? Icons.picture_as_pdf
                                      : Icons.image,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                material.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${material.courseName}\nUploaded by: ${material.uploadedBy}',
                              ),
                              isThreeLine: true,
                              trailing: IconButton(
                                tooltip: 'Download and open',
                                icon: const Icon(Icons.download),
                                onPressed: () => _downloadAndOpen(material),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _courseChip(String course, MaterialsProvider provider) {
    final selected = provider.selectedCourse == course;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ActionChip(
        label: Text(course),
        onPressed: () => provider.filterByCourse(course),
        backgroundColor: selected ? const Color(0xFF6C63FF) : Colors.white,
        labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
      ),
    );
  }
}
