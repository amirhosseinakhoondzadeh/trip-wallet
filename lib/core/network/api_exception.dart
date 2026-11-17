/// A failure while talking to the rates API.
sealed class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The request never got an answer: no connection, DNS failure or timeout.
class NetworkException extends ApiException {
  const NetworkException(super.message);
}

/// The server answered with an error status.
class ServerException extends ApiException {
  const ServerException(this.statusCode, super.message);

  final int statusCode;
}

/// The server answered, but the body was not what the app expects.
class FormatApiException extends ApiException {
  const FormatApiException(super.message);
}
