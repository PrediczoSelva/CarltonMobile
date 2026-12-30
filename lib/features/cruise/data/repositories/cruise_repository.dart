import '../../domain/entities/cruise.dart';
import '../../domain/entities/cruise_destination.dart';
import '../../domain/entities/cruise_search_criteria.dart';
import '../../domain/entities/cruise_sailing_option.dart';

abstract class CruiseRepository {
  Future<List<Cruise>> searchCruises(CruiseSearchCriteria criteria);
  Future<List<CruiseDestination>> getDestinations();
  Future<CruiseSailingOption> getSailingDetail(String cruiseId, String dateOrRef);
}
