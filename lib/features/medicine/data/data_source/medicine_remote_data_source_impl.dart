import 'dart:io';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:rx_locator/core/error/failures.dart';
import 'package:rx_locator/features/medicine/data/model/medicine_model.dart';
import 'medicine_remote_data_source.dart';

class MedicineRemoteDataSourceImpl implements MedicineRemoteDataSource {
  final SupabaseClient supabaseClient;

  MedicineRemoteDataSourceImpl({required this.supabaseClient});

  /// 🔹 Default fallback image URL
  static const String defaultImageUrl =
      'https://upload.wikimedia.org/wikipedia/commons/thumb/a/ac/No_image_available.svg/480px-No_image_available.svg.png';

  // ============================================================
  // 🔹 Helper: Upload image to Supabase Storage
  // ============================================================
  Future<String> _uploadMedicineImage(File? imageFile) async {
    if (imageFile == null) return defaultImageUrl;

    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) {
        throw const ServerFailure('User not authenticated.');
      }

      final imagePath = '$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await supabaseClient.storage
          .from('medicine_images')
          .upload(imagePath, imageFile);

      final imageUrl = supabaseClient.storage
          .from('medicine_images')
          .getPublicUrl(imagePath);

      return imageUrl;
    } on StorageException catch (e) {
      throw ServerFailure('Image upload failed: ${e.message}');
    } catch (e) {
      throw ServerFailure('Unexpected error: $e');
    }
  }

  // ============================================================
  // 🔹 Debug: Check authentication state
  // ============================================================
  Future<void> _debugAuthState() async {
    final user = supabaseClient.auth.currentUser;
    print('🔐 Current User: ${user?.id}');
    print('🔐 User Email: ${user?.email}');

    if (user != null) {
      final pharmacy = await supabaseClient
          .from('pharmacies')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();
      print('🏪 Pharmacy Profile: $pharmacy');
    }
  }

  // ============================================================
  // 🔹 Add new medicine (with RLS pharmacy check)
  // ============================================================
  @override
  Future<void> addMedicine(MedicineModel medicine, {File? imageFile}) async {
    try {
      await _debugAuthState();

      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) {
        throw const ServerFailure('User not authenticated. Please log in.');
      }

      // 🔍 Get pharmacy_id of this user
      final pharmacyResponse = await supabaseClient
          .from('pharmacies')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (pharmacyResponse == null) {
        throw const ServerFailure(
          'Pharmacy profile not found. Please complete your pharmacy registration first.',
        );
      }

      final pharmacyId = pharmacyResponse['id'] as String;

      // 🔹 Image handling: only upload if a new file is provided; otherwise keep existing URL
      String imageUrl = medicine.imageUrl ?? defaultImageUrl;
      if (imageFile != null) {
        try {
          imageUrl = await _uploadMedicineImage(imageFile);
          print('📸 Image uploaded successfully: $imageUrl');
        } catch (e) {
          print('❌ Image upload failed, preserving existing/default URL: $e');
          // Keep existing/default imageUrl
        }
      }

      final data = medicine.toJson();
      data['pharmacy_id'] = pharmacyId;
      data['image_url'] = imageUrl;
      data['created_at'] = DateTime.now().toIso8601String();

      final response = await supabaseClient
          .from('medicines')
          .insert(data)
          .select()
          .single();

      print('✅ Medicine added for pharmacy_id: $pharmacyId');
    } on PostgrestException catch (e) {
      throw ServerFailure('Database error: ${e.message}');
    } catch (e) {
      throw ServerFailure('Unexpected error: $e');
    }
  }

  // ============================================================
  // 🔹 Update medicine (RLS-safe)
  // ============================================================
  @override
  Future<void> updateMedicine(MedicineModel medicine, {File? imageFile}) async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) throw const ServerFailure('User not authenticated.');

      // Check ownership
      final pharmacyResponse = await supabaseClient
          .from('pharmacies')
          .select('id')
          .eq('user_id', userId)
          .single();

      final pharmacyId = pharmacyResponse['id'] as String;

      // 🔹 SIMPLE IMAGE HANDLING - FIXED
      String imageUrl = medicine.imageUrl ?? defaultImageUrl;
      if (imageFile != null) {
        try {
          imageUrl = await _uploadMedicineImage(imageFile);
          print('📸 Image uploaded successfully: $imageUrl');
        } catch (e) {
          print('❌ Image upload failed, keeping existing image: $e');
          // Keep existing image URL if upload fails
        }
      }

      final data = medicine.toJson();
      data['image_url'] = imageUrl;

      await supabaseClient
          .from('medicines')
          .update(data)
          .eq('id', medicine.id!)
          .eq('pharmacy_id', pharmacyId);

      print('🔄 Medicine updated for pharmacy_id: $pharmacyId');
    } on PostgrestException catch (e) {
      throw ServerFailure('Database error: ${e.message}');
    } catch (e) {
      throw ServerFailure('Unexpected error: $e');
    }
  }

  // ============================================================
  // 🔹 Get all available medicines
  // ============================================================
  @override
  Future<List<MedicineModel>> getAllMedicines() async {
    try {
      final List<dynamic> response = await supabaseClient
          .from('medicines')
          .select('*, pharmacies(pharmacy_name, address, phone)')
          .eq('is_available', true)
          .order('medicine_name');

      return response
          .map((json) => MedicineModel.fromJson(json))
          .cast<MedicineModel>()
          .toList();
    } on PostgrestException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  // ============================================================
  // 🔹 Search medicines
  // ============================================================
  @override
  Future<List<MedicineModel>> searchMedicine(String query) async {
    try {
      final List<dynamic> response = await supabaseClient
          .from('medicines')
          .select('*, pharmacies(pharmacy_name, address, phone)')
          .or('medicine_name.ilike.%$query%,generic_name.ilike.%$query%')
          .eq('is_available', true)
          .order('medicine_name');

      return response
          .map((json) => MedicineModel.fromJson(json))
          .cast<MedicineModel>()
          .toList();
    } on PostgrestException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  // ============================================================
  // 🔹 Get single medicine detail
  // ============================================================
  @override
  Future<MedicineModel> getMedicineDetail(String medicineId) async {
    try {
      final dynamic response = await supabaseClient
          .from('medicines')
          .select('*, pharmacies(pharmacy_name, address, phone)')
          .eq('id', medicineId)
          .single();

      return MedicineModel.fromJson(response);
    } on PostgrestException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  // ============================================================
  // 🔹 Get medicines of current pharmacy
  // ============================================================
  @override
  Future<List<MedicineModel>> getPharmacyMedicine(String pharmacyId) async {
    try {
      final List<dynamic> response = await supabaseClient
          .from('medicines')
          .select()
          .eq('pharmacy_id', pharmacyId)
          .order('created_at', ascending: false);

      return response
          .map((json) => MedicineModel.fromJson(json))
          .cast<MedicineModel>()
          .toList();
    } on PostgrestException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  // ============================================================
  // 🔹 Get medicines by category
  // ============================================================
  @override
  Future<List<MedicineModel>> getMedicineByCategory(String category) async {
    try {
      final List<dynamic> response = await supabaseClient
          .from('medicines')
          .select('*, pharmacies(pharmacy_name, address, phone)')
          .eq('category', category)
          .eq('is_available', true)
          .order('medicine_name');

      return response
          .map((json) => MedicineModel.fromJson(json))
          .cast<MedicineModel>()
          .toList();
    } on PostgrestException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  // 🔍 Search nearby medicines
  @override
  Future<List<MedicineModel>> searchNearbyMedicine(
    String query,
    double latitude,
    double longitude,
  ) async {
    try {
      // Fetch medicines with joined pharmacy details
      final List<dynamic> response = await supabaseClient
          .from('medicines')
          .select('*, pharmacies(pharmacy_name, address, phone, latitude, longitude)')
          .or('medicine_name.ilike.%$query%,generic_name.ilike.%$query%')
          .eq('is_available', true);

      // Map to models
      final items = response
          .map((json) => MedicineModel.fromJson(json))
          .cast<MedicineModel>()
          .toList();

      // Filter by actual distance using pharmacy coords (if present)
      double _km(double lat1, double lon1, double lat2, double lon2) {
        const r = 6371.0;
        double dLat = (lat2 - lat1) * (pi / 180.0);
        double dLon = (lon2 - lon1) * (pi / 180.0);
        final a = sin(dLat / 2) * sin(dLat / 2) +
            cos(lat1 * (pi / 180.0)) * cos(lat2 * (pi / 180.0)) *
                sin(dLon / 2) * sin(dLon / 2);
        final c = 2 * atan2(sqrt(a), sqrt(1 - a));
        return r * c;
      }

      final withDistance = <({MedicineModel med, double? distance})>[];
      for (final m in items) {
        final json = response[items.indexOf(m)] as Map<String, dynamic>;
        final pharmacy = json['pharmacies'] as Map<String, dynamic>?;
        final plat = (pharmacy?['latitude'] as num?)?.toDouble();
        final plon = (pharmacy?['longitude'] as num?)?.toDouble();
        if (plat == null || plon == null) {
          withDistance.add((med: m, distance: null));
        } else if (plat.abs() < 1e-6 && plon.abs() < 1e-6) {
          // skip invalid coords
          continue;
        } else {
          final d = _km(latitude, longitude, plat, plon);
          withDistance.add((med: m, distance: d));
        }
      }

      // Keep only items with a computed distance and within a reasonable radius (e.g., 50km)
      final filtered = withDistance
          .where((e) => e.distance != null && e.distance!.isFinite && !e.distance!.isNaN)
          .where((e) => e.distance! <= 50.0)
          .toList()
        ..sort((a, b) => a.distance!.compareTo(b.distance!));

      return filtered.map((e) => e.med).toList();
    } on PostgrestException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}
