import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

Future<Either<Failure, T>> apiCall<T>(Future<T> Function() req) async {
  try {
    return Right(await req());
  } on DioException catch (e) {
    return Left(mapDioException(e));
  } on FormatException {
    return const Left(UnknownFailure('Unexpected server response'));
  } on TypeError {
    return const Left(UnknownFailure('Unexpected server response'));
  }
}

Failure mapDioException(DioException e) {
  final err = e.error;
  if (err is Failure) return err;

  return switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError => const NetworkFailure(),
    DioExceptionType.badResponse => _fromResponse(e.response),
    DioExceptionType.cancel => const UnknownFailure('Request cancelled'),
    DioExceptionType.badCertificate ||
    DioExceptionType.unknown => const UnknownFailure(),
    DioExceptionType.transformTimeout => throw UnimplementedError(),
  };
}

Failure _fromResponse(Response<dynamic>? res) {
  final status = res?.statusCode ?? 0;
  final data = res?.data;
  final message = data is Map && data['message'] is String
      ? data['message'] as String
      : null;
  return switch (status) {
    400 || 422 => ValidationFailure(message ?? 'Invalid request'),
    401 =>
      message == null
          ? const UnauthroizedFailure()
          : UnauthroizedFailure(message),
    403 =>
      message == null ? const ForbiddenFailure() : ForbiddenFailure(message),
    404 => const NotFoundFailure(),
    409 => const NotFoundFailure(),
    >= 500 => const ServerFailure(),
    _ => const UnknownFailure(),
  };
}
