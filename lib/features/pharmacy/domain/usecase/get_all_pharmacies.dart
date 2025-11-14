import 'package:dartz/dartz.dart';
import 'package:rx_locator/core/error/failures.dart';
import 'package:rx_locator/core/usecase/usecase.dart';
import 'package:rx_locator/features/pharmacy/domain/entity/pharmacy_entity.dart';
import 'package:rx_locator/features/pharmacy/domain/repository/pharmacy_repository.dart';

class GetAllPharmacies implements UseCase<List<PharmacyEntity>, NoParams> {
  final PharmacyRepository repository;
  GetAllPharmacies(this.repository);

  @override
  Future<Either<Failure, List<PharmacyEntity>>> call(NoParams params) {
    return repository.getAllPharmacies();
  }
}
