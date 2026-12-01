import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../models/player_movement_model.dart';

abstract interface class PlayerMovementRemoteDataSource {
  /// [seasonYear]가 없으면 서버가 지금 대비 중인 시즌을 고른다.
  Future<PlayerMovementsModel> getPlayerMovements({int? seasonYear});
}

/// `GET /player-movements` (KAN-113 명세 v1).
class PlayerMovementRemoteDataSourceImpl
    implements PlayerMovementRemoteDataSource {
  const PlayerMovementRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<PlayerMovementsModel> getPlayerMovements({int? seasonYear}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/player-movements',
        queryParameters: {'seasonYear': ?seasonYear},
      );
      final data = response.data;
      if (data == null) throw const ServerException();
      return PlayerMovementsModel.fromJson(data);
    } on DioException catch (e) {
      // 서버 배포 전에는 404다. 카드를 숨기면 되니 따로 구분만 해 둔다.
      if (e.response?.statusCode == 404) throw const NotFoundException();
      throw const ServerException();
    }
  }
}
