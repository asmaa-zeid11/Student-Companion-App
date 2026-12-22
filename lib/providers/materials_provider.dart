import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';

import 'package:flutter/foundation.dart';

import '../models/material_model.dart';
import '../services/materials_service.dart';

class MaterialsProvider extends ChangeNotifier {
  final MaterialsService _service;

  MaterialsProvider({MaterialsService? service})
    : _service = service ?? MaterialsService();

  StreamSubscription<List<MaterialModel>>? _subscription;

  List<MaterialModel> _allMaterials = [];
  List<MaterialModel> _visibleMaterials = [];
  bool _isLoading = false;
  bool _isDownloading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedCourse = 'All';

  List<MaterialModel> get materials => List.unmodifiable(_visibleMaterials);
  bool get isLoading => _isLoading;
  bool get isDownloading => _isDownloading;
  String? get errorMessage => _errorMessage;
  String get selectedCourse => _selectedCourse;

  List<String> get courses {
    final names = _allMaterials.map((item) => item.courseName).toSet().toList()
      ..sort();
    return ['All', ...names];
  }

  Future<void> loadMaterials() async {
    if (_subscription != null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _service.getMaterials().listen(
      (items) {
        _allMaterials = items;
        if (_selectedCourse != 'All' &&
            !_allMaterials.any((item) => item.courseName == _selectedCourse)) {
          _selectedCourse = 'All';
        }
        _applyFilters();
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = error.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> uploadMaterial({
    required PlatformFile file,
    required String title,
    required String courseName,
    required String fileType,
    required String uploadedBy,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.uploadMaterial(
        file: file,
        title: title,
        courseName: courseName,
        fileType: fileType,
        uploadedBy: uploadedBy,
      );
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<File> downloadMaterial(MaterialModel material) async {
    _isDownloading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _service.downloadMaterial(material);
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isDownloading = false;
      notifyListeners();
    }
  }

  void searchMaterials(String query) {
    _searchQuery = query.toLowerCase().trim();
    _applyFilters();
    notifyListeners();
  }

  void filterByCourse(String course) {
    _selectedCourse = course;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    _visibleMaterials = _allMaterials.where((material) {
      final queryMatch =
          material.title.toLowerCase().contains(_searchQuery) ||
          material.courseName.toLowerCase().contains(_searchQuery) ||
          material.uploadedBy.toLowerCase().contains(_searchQuery);
      final courseMatch =
          _selectedCourse == 'All' || material.courseName == _selectedCourse;
      return queryMatch && courseMatch;
    }).toList();
  }

  Future<void> deleteMaterial(String id) async {
    _errorMessage = null;
    try {
      await _service.deleteMaterial(id);
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
