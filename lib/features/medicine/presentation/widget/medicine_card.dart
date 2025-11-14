import 'package:flutter/material.dart';
import 'package:rx_locator/features/medicine/domain/entities/medicine_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rx_locator/features/patient/presentation/bloc/favorite_bloc.dart';
import 'package:rx_locator/features/patient/presentation/bloc/favorite_state.dart';
import 'package:rx_locator/features/patient/presentation/bloc/favorite_event.dart';
import 'package:rx_locator/features/patient/domain/entity/favorite_entity.dart';

class MedicineCard extends StatelessWidget {
  final MedicineEntity medicine;
  final VoidCallback onTap;
  final bool showCategory;
  // Optional: if provided, show favorite icon wired to sqflite favorites
  final String? patientId;

  const MedicineCard({
    super.key,
    required this.medicine,
    required this.onTap,
    this.showCategory = true,
    this.patientId,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.blue[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.medication, color: Colors.blue),
        ),
        title: Text(
          medicine.medicineName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Generic: ${medicine.genericName}',
              style: const TextStyle(fontSize: 14),
            ),
            Text(
              'Manufacturer: ${medicine.manufacturer}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (showCategory) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  medicine.category,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ),
            ],
          ],
        ),
        trailing: patientId == null
            ? const Icon(Icons.chevron_right, color: Colors.grey)
            : BlocBuilder<FavoriteBloc, FavoriteState>(
                builder: (context, state) {
                  final isFavorite = state is FavoritesLoaded &&
                      state.favorites.any((f) => f.itemId == medicine.id && f.type == FavoriteType.medicine);
                  return IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.red : Colors.grey,
                    ),
                    onPressed: () {
                      if (patientId == null) return;
                      context.read<FavoriteBloc>().add(
                        ToggleFavoriteEvent(
                          patientId: patientId!,
                          itemId: medicine.id,
                          type: FavoriteType.medicine,
                          itemName: medicine.medicineName,
                          itemImage: medicine.imageUrl,
                          itemPrice: medicine.price,
                        ),
                      );
                    },
                  );
                },
              ),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}